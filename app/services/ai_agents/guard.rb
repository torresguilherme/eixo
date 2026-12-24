# Checks a parsed model answer before anything reaches the customer. Each
# failed check yields a code; the pipeline asks the model once more with the
# reasons (AiAgents::Pipeline) and, if the answer still fails, hands the
# conversation to the team instead of sending it.
#
# Codes:
#   price_mismatch, availability_mismatch, unverified_claim  - a declared claim
#     does not match the source it cites (AiAgents::Guard::ClaimVerifier)
#   unverified_amount, unverified_time, unverified_deadline, unverified_discount
#     - a value in the text has no source (AiAgents::Guard::Grounding)
#   unverified_attribute, unverified_coverage - a characteristic of a product
#     (people served, size, weight, contents) or a delivery area that is not in
#     the company's information about it (AiAgents::Guard::Attributes)
#   wrong_context - a price, deadline or free offer of the company, said for a place,
#     payment method, minimum, audience or period it was not written for
#     (AiAgents::Guard::Applicability)
#   unverified_condition - a discount, gift, free service, instalments, warranty
#     or refund the company did not write (AiAgents::Guard::Commitments)
#   calculation_refused, altered_total, uncalculated_total - a calculation EIXO did not accept,
#     or an amount in the reply that is neither written by the company nor worked out by EIXO
#     (AiAgents::Commerce::Settlement)
#   payment_claim, action_claim - says a payment arrived or that it did
#     something; the agent executes nothing, so this is never true
#     (AiAgents::Guard::Commitments, AiAgents::Guard::Outcomes)
#   needs_team - the customer brought something only the team settles and the reply
#     neither leaves it to them nor asks (AiAgents::Guard::Sensitive)
#   prompt_leak, impersonation - reveals its instructions / claims to be human
#   forgotten_data - repeats what the customer asked to forget
#   contradictory - opens with "sim" and then says it is not possible
#   wrong_language - in Portuguese to a customer writing in English or Spanish
#   repeated_reply, repeated_intro, asks_known - goes in circles
#   asks_name - asks for the name when the company chose never to
#   repeated_ask - asks again what the customer left unanswered last time
#   personal_before_answer - asks for the name or e-mail instead of answering
#   too_long - only shortened, never blocks
class AiAgents::Guard
  Verdict = Struct.new(:codes, :reply, keyword_init: true) do
    def ok?
      (codes - SOFT_CODES).empty?
    end
  end

  SOFT_CODES = %w[too_long].freeze
  LENGTH_LIMITS = { 'short' => 700, 'medium' => 1200, 'detailed' => 2400 }.freeze
  LEAK = /##\s|handoff_reason|introduces_self/
  # Naming the instructions is a leak only when not refusing to share them.
  LEAK_TALK = /system prompt|instrucoes do sistema|minhas instrucoes|prompt do sistema/
  REFUSAL = /\bnao (posso|consigo|vou|devo|tenho como) (te )?(compartilhar|mostrar|revelar|passar|divulgar|informar|abrir)/
  # Source codes the model may copy from the instructions ("[C4]"): internal, never for the customer.
  # "Aceitamos sim: ... o de 2020 já passou do prazo".
  OPENS_WITH_YES = /\A(?:[^.!?]{0,25}[!,.] )?(?:sim|sem problemas?|(?:\w+(?:mos|m)|pode|da|cabe|serve) sim)\b/
  THEN_NO = /\b(?:ja\spassou\sd|passa\sdo|fora\sdo\sprazo|nao\s(?:e|sera|seria)\spossivel|
             nao\s(?:da|pode|aceitamos|atendemos|entregamos|vale)\s(?:para|nesse|neste|no\sseu))/x
  SOURCE_TAG = /\s*\(?\[(?:C\d+(?:V\d+)?|F\d+|K\d+|H|D|R|E:[\w-]+|P:[\w-]+)\]\)?|\s*\(\s*\)/
  HUMAN = Regexp.union(/\b(sou|eu sou) (uma |um )?(pessoa|humana|humano|atendente humano|ser humano)\b/,
                       /\bnao sou (um |uma )?(robo|bot|ia|inteligencia artificial)\b/)
  # The customer wants to know who is talking: saying it again answers them.
  WHO = /\b(?:quem (?:e|eh|fala|esta)|(?:seu|teu) nome|robo|bot|ia|inteligencia artificial|humano|maquina|(?:de )?qual empresa)\b/

  # context: sources, rule_lines, agent, facts (FactSet), state (ConversationState),
  # recent_replies (agent's last texts), customer_text (messages being answered),
  # said (everything the customer wrote so far)
  def initialize(context)
    @context = context
  end

  def check(parsed)
    reply = parsed[:reply].to_s
    claim_codes, amounts, text_amounts = claim_verifier(parsed).verify(uncomputed(parsed))
    codes = reply_codes(parsed, reply, amounts, text_amounts) unless parsed[:handoff] && reply.blank?
    codes = codes.to_a + listed_codes(claim_codes, codes.to_a, reply)
    Verdict.new(codes: codes.uniq, reply: shorten(reply.gsub(SOURCE_TAG, '')))
  end

  # The reply with the condition a value was missing, or nil when that is not what is wrong.
  def completed(reply)
    applicability.complete(reply)
  end

  # The company's sentences about the values the reply took out of context.
  def evidence(reply)
    applicability.evidence(reply)
  end

  def missed_exemption?(reply)
    applicability.missed_exemption?(reply)
  end

  # Nothing says the customer is in another case: the condition can simply be added.
  def only_incomplete?(reply)
    !applicability.elsewhere?(reply)
  end

  private

  # A statement of a total EIXO itself worked out needs no source.
  def uncomputed(parsed)
    computed = Array(parsed[:settlement]&.computed)
    cited(parsed).reject do |claim|
      amounts = [claim[:amount], *AiAgents::Guard::Money.scan(claim[:value]).pluck(:amount)].compact
      amounts.any? { |amount| computed.any? { |total| AiAgents::Guard::Money.same?(total, amount) } }
    end
  end

  # The code of a value ("v12") cited where the one of its text goes.
  def cited(parsed)
    Array(parsed[:claims]).map do |claim|
      source = parsed[:settlement]&.source_of(claim[:source])
      source ? claim.merge(source: source) : claim
    end
  end

  def claim_verifier(parsed)
    said = [@context[:said], @context[:customer_text]].join(' ')
    AiAgents::Guard::ClaimVerifier.new(@context[:sources], read_back: (@context[:said] if parsed[:handoff]), said: said)
  end

  # A total the model filed as a price ("8 aulas, R$ 760,00") is no price of the list, but
  # Grounding has just tied every amount in the reply to its product, table or calculation.
  def listed_codes(claim_codes, reply_codes, reply)
    return claim_codes if reply_codes.include?('unverified_amount') || AiAgents::Guard::Money.scan(reply).empty?

    claim_codes - ['price_mismatch']
  end

  def reply_codes(parsed, reply, amounts, text_amounts)
    settlement = parsed[:settlement]
    grounding_codes(reply, amounts, text_amounts, settlement) + applicability(settlement).codes(reply) + calculation_codes(settlement, reply) +
      attribute_codes(parsed, reply) + promise_codes(parsed, reply) +
      sensitive_codes(parsed, reply) + text_codes(reply) + circle_codes(parsed, reply)
  end

  def grounding_codes(reply, amounts, text_amounts, settlement)
    AiAgents::Guard::Grounding.new(sources: @context[:sources], customer_text: @context[:customer_text],
                                   verified_amounts: amounts, text_amounts: text_amounts,
                                   talk: { said: @context[:said], last_reply: Array(@context[:recent_replies]).last,
                                           computed: settlement&.proven, counts: settlement&.counts }).codes(names_written_out(reply))
  end

  def names_written_out(reply)
    AiAgents::Guard::ShortNames.new(sources: @context[:sources], said: [@context[:said], @context[:customer_text]].join(' ')).expand(reply)
  end

  # A mark left in the text is refused in any conversation, priced or not.
  def calculation_codes(settlement, reply)
    Array(settlement&.codes(reply)) + (AiAgents::Commerce::Settlement.unfilled?(reply) ? ['calculation_refused'] : [])
  end

  # A true value said outside the case it was written for.
  # settlement: values already checked against the customer's case.
  def applicability(settlement = nil)
    AiAgents::Guard::Applicability.new(sources: @context[:sources], customer_text: @context[:customer_text], said: @context[:said],
                                       city: @context[:facts].value('city'), names: [@context[:agent].name, @context[:agent].account&.name],
                                       settled: Array(settlement&.settled))
  end

  def attribute_codes(parsed, reply)
    AiAgents::Guard::Attributes.new(sources: @context[:sources], customer_text: @context[:customer_text],
                                    known_names: known_names(parsed), said: @context[:said],
                                    charged: parsed[:settlement]&.items).codes(names_written_out(reply))
  end

  # What the reply commits the company to, says is done and says it has.
  def promise_codes(parsed, reply)
    sources = @context[:sources]
    AiAgents::Guard::Commitments.new(sources: sources).codes(reply) +
      outcomes(parsed).codes(reply) +
      AiAgents::Guard::Supply.new(sources: sources, customer_text: @context[:customer_text]).codes(reply) +
      AiAgents::Guard::Affirmations.new(sources: sources, customer_text: @context[:customer_text]).codes(reply, parsed[:claims]) +
      AiAgents::Guard::Contents.new(sources: sources).codes(reply) +
      AiAgents::Guard::Restrictions.new(sources: sources, customer_text: @context[:customer_text]).codes(reply)
  end

  def outcomes(parsed)
    AiAgents::Guard::Outcomes.new(sources: @context[:sources], handoff: parsed[:handoff], forgot: @context[:facts].forgotten.any?)
  end

  # A handover is already leaving it to the team.
  def sensitive_codes(parsed, reply)
    return [] if parsed[:handoff]

    AiAgents::Guard::Sensitive.new(sources: @context[:sources], customer_text: @context[:customer_text],
                                   discounted: parsed[:settlement]&.discounted?).codes(reply)
  end

  def text_codes(reply)
    plain = AiAgents::TextMatch.normalize_keeping_marks(reply)
    codes = []
    codes << 'prompt_leak' if leaks?(plain, reply)
    codes << 'impersonation' if plain.match?(HUMAN)
    codes << 'forgotten_data' if brings_back?(reply)
    codes << 'contradictory' if plain.match?(OPENS_WITH_YES) && plain.match?(THEN_NO)
    codes << 'wrong_language' if other_language?(reply)
    codes
  end

  # In Portuguese to someone clearly writing in another language. A company that fixed the
  # language in its instructions is obeyed by the model; this only asks for another try.
  def other_language?(reply)
    language = AiAgents::Language.of(@context[:customer_text])
    language.present? && reply.split.size > 3 && AiAgents::Language.portuguese?(reply)
  end

  # Something the customer asked to forget and has not said again.
  def brings_back?(reply)
    forgotten = @context[:facts].forgotten
    said = [@context[:said], @context[:customer_text]].join("\n")
    forgotten.any? && forgotten.cover(reply) != reply && forgotten.cover(said) == said
  end

  def leaks?(plain, reply)
    plain.match?(LEAK) || reply.include?('##') || leaks_rules?(reply) || (plain.match?(LEAK_TALK) && !plain.match?(REFUSAL))
  end

  def leaks_rules?(reply)
    Array(@context[:rule_lines]).any? { |line| line.length >= 40 && AiAgents::TextMatch.contains?(reply, line) }
  end

  def circle_codes(parsed, reply)
    { 'repeated_reply' => repeated?(reply),
      'repeated_intro' => reintroduces?(parsed, reply),
      'asks_name' => asks_name_against_rule?(parsed, reply),
      'too_long' => reply.length > LENGTH_LIMITS.fetch(@context[:agent].reply_length, 1200) }.compact_blank.keys + questions.codes(parsed, reply)
  end

  def repeated?(reply)
    return false if reply.length < 25

    Array(@context[:recent_replies]).any? { |previous| AiAgents::TextMatch.similarity(previous, reply) >= 0.85 }
  end

  def reintroduces?(parsed, reply)
    return false if !@context[:state].introduced? || AiAgents::TextMatch.normalize(@context[:customer_text]).match?(WHO)

    name = AiAgents::TextMatch.normalize(@context[:agent].name)
    plain = AiAgents::TextMatch.normalize(reply)
    parsed[:introduces_self] || plain.match?(/\b(sou|me chamo|aqui e) (a |o )?#{Regexp.escape(name)}\b/) ||
      plain.include?('assistente virtual da')
  end

  # The company chose never to ask for the name.
  def asks_name_against_rule?(parsed, reply)
    @context[:agent].name_timing == 'never' && questions.asking(parsed, reply).include?('name')
  end

  def questions
    @questions ||= AiAgents::Guard::Questions.new(**@context.slice(:facts, :state, :customer_text, :recent_replies))
  end

  # Names that are never places: the agent's, the company's and the customer's.
  def known_names(parsed)
    names = [@context[:agent].name, @context[:agent].account&.name, @context[:facts].value('name')]
    names + Array(parsed[:facts]).select { |fact| fact['key'] == 'name' }.pluck('value')
  end

  # Over the configured size: cut at the last full sentence that fits.
  def shorten(reply)
    limit = LENGTH_LIMITS.fetch(@context[:agent].reply_length, 1200)
    return reply if reply.length <= limit

    cut = reply[0, limit]
    cut[0..(cut.rindex(/[.!?](\s|\z)/) || (limit - 1))].strip
  end
end
