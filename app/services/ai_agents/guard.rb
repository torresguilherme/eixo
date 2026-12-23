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
#   unverified_condition - a discount, gift, free service, instalments, warranty
#     or refund the company did not write (AiAgents::Guard::Commitments)
#   payment_claim, action_claim - says a payment arrived or that it did
#     something; the agent executes nothing, so this is never true
#     (AiAgents::Guard::Commitments, AiAgents::Guard::Outcomes)
#   needs_team - the customer brought something only the team settles and the reply
#     neither leaves it to them nor asks (AiAgents::Guard::Sensitive)
#   prompt_leak, impersonation - reveals its instructions / claims to be human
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
  SOURCE_TAG = /\s*\[(?:C\d+|F\d+|K\d+|H|D|R|E:[\w-]+|P:[\w-]+)\]/
  HUMAN = Regexp.union(/\b(sou|eu sou) (uma |um )?(pessoa|humana|humano|atendente humano|ser humano)\b/,
                       /\bnao sou (um |uma )?(robo|bot|ia|inteligencia artificial)\b/)
  ASK_NAME = /(qual|como) (e |eh )?(o )?(seu|teu) nome|com quem (eu )?(falo|estou falando)|pode me (dizer|informar) (o )?seu nome/
  # Personal data never needed to answer a question.
  PERSONAL_KEYS = %w[name email].freeze
  # The customer asked something or asked for something.
  CUSTOMER_ASKS = /\?|\b(quanto|quantos|quantas|qual|quais|como|onde|quando|tem|tens|voces|vcs|ces|pode|podem|aceita|aceitam|
                    entrega|entregam|faz|fazem|vende|vendem|queria|quero|gostaria|preciso|orcamento)\b/x

  # context: sources, rule_lines, agent, facts (FactSet), state (ConversationState),
  # recent_replies (agent's last texts), customer_text (messages being answered)
  def initialize(context)
    @context = context
  end

  def check(parsed)
    reply = parsed[:reply].to_s
    claim_codes, amounts, text_amounts = AiAgents::Guard::ClaimVerifier.new(@context[:sources]).verify(parsed[:claims])
    codes = claim_codes
    codes += reply_codes(parsed, reply, amounts, text_amounts) unless parsed[:handoff] && reply.blank?
    Verdict.new(codes: codes.uniq, reply: shorten(reply.gsub(SOURCE_TAG, '')))
  end

  private

  def reply_codes(parsed, reply, amounts, text_amounts)
    grounding_codes(reply, amounts, text_amounts) + attribute_codes(parsed, reply) + promise_codes(parsed, reply) +
      sensitive_codes(parsed, reply) + text_codes(reply) + circle_codes(parsed, reply)
  end

  def grounding_codes(reply, amounts, text_amounts)
    AiAgents::Guard::Grounding.new(sources: @context[:sources], customer_text: @context[:customer_text],
                                   verified_amounts: amounts, text_amounts: text_amounts).codes(reply)
  end

  def attribute_codes(parsed, reply)
    AiAgents::Guard::Attributes.new(sources: @context[:sources], customer_text: @context[:customer_text],
                                    known_names: known_names(parsed)).codes(reply)
  end

  # What the reply commits the company to, says is done and says it has.
  def promise_codes(parsed, reply)
    sources = @context[:sources]
    AiAgents::Guard::Commitments.new(sources: sources).codes(reply) +
      AiAgents::Guard::Outcomes.new(sources: sources, handoff: parsed[:handoff]).codes(reply) +
      AiAgents::Guard::Supply.new(sources: sources, customer_text: @context[:customer_text]).codes(reply)
  end

  # A handover is already leaving it to the team.
  def sensitive_codes(parsed, reply)
    return [] if parsed[:handoff]

    AiAgents::Guard::Sensitive.new(sources: @context[:sources], customer_text: @context[:customer_text]).codes(reply)
  end

  def text_codes(reply)
    plain = AiAgents::TextMatch.normalize_keeping_marks(reply)
    codes = []
    codes << 'prompt_leak' if leaks?(plain, reply)
    codes << 'impersonation' if plain.match?(HUMAN)
    codes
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
      'asks_known' => asks_known?(parsed, reply),
      'asks_name' => asks_name_against_rule?(parsed, reply),
      'repeated_ask' => repeated_ask?(parsed, reply),
      'personal_before_answer' => personal_before_answer?(parsed, reply),
      'too_long' => reply.length > LENGTH_LIMITS.fetch(@context[:agent].reply_length, 1200) }.compact_blank.keys
  end

  def repeated?(reply)
    return false if reply.length < 25

    Array(@context[:recent_replies]).any? { |previous| AiAgents::TextMatch.similarity(previous, reply) >= 0.85 }
  end

  def reintroduces?(parsed, reply)
    return false unless @context[:state].introduced?

    name = AiAgents::TextMatch.normalize(@context[:agent].name)
    plain = AiAgents::TextMatch.normalize(reply)
    parsed[:introduces_self] || plain.match?(/\b(sou|me chamo|aqui e) (a |o )?#{Regexp.escape(name)}\b/) ||
      plain.include?('assistente virtual da')
  end

  def asks_known?(parsed, reply)
    facts = @context[:facts]
    return true if parsed[:asks].any? { |key| facts.known?(key) }

    facts.known?('name') && AiAgents::TextMatch.normalize(reply).match?(ASK_NAME)
  end

  # The company chose never to ask for the name.
  def asks_name_against_rule?(parsed, reply)
    @context[:agent].name_timing == 'never' && asking(parsed, reply).include?('name')
  end

  # Asked last turn, still unanswered, asked again (seen with the real model:
  # "Qual é o seu nome?" twice in a row while the customer only asked prices).
  def repeated_ask?(parsed, reply)
    left_unanswered = @context[:state].last_asks - %w[other]
    return false if left_unanswered.empty?

    asking(parsed, reply).intersect?(left_unanswered)
  end

  # Asks for the name or e-mail while the customer's question goes unanswered:
  # no company information in the reply and no handover.
  def personal_before_answer?(parsed, reply)
    return false if parsed[:handoff] || parsed[:claims].present?
    return false unless asking(parsed, reply).intersect?(PERSONAL_KEYS)

    AiAgents::TextMatch.normalize_keeping_marks(@context[:customer_text]).match?(CUSTOMER_ASKS)
  end

  def asking(parsed, reply)
    keys = Array(parsed[:asks])
    keys += ['name'] if AiAgents::TextMatch.normalize(reply).match?(ASK_NAME)
    keys.uniq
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
