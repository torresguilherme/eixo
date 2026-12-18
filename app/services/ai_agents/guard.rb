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
#   payment_claim, action_claim - says a payment arrived or that it did
#     something; the agent executes nothing, so this is never true
#   prompt_leak, impersonation - reveals its instructions / claims to be human
#   repeated_reply, repeated_intro, asks_known - goes in circles
#   too_long - only shortened, never blocks
class AiAgents::Guard
  Verdict = Struct.new(:codes, :reply, keyword_init: true) do
    def ok?
      (codes - SOFT_CODES).empty?
    end
  end

  SOFT_CODES = %w[too_long].freeze
  LENGTH_LIMITS = { 'short' => 700, 'medium' => 1200, 'detailed' => 2400 }.freeze
  PAYMENT = Regexp.union(
    /(pagamento|pix|transferencia|deposito|boleto)[^.!?\n]{0,40}\b(foi |esta |ja )?(confirmad|recebid|aprovad|compensad|identificad)/,
    /\b(recebemos|confirmamos|identificamos|caiu) (o |seu |a |sua )?(pagamento|pix|transferencia)/
  )
  ACTION = Regexp.union(
    /\b(agendei|reservei|registrei|cadastrei|enviei|emiti|gerei|cancelei|alterei|marquei|reembolsei|estornei)\b/,
    /\b(esta|foi|ficou|ja esta) (agendad|reservad|marcad|registrad|cancelad|confirmad)[oa]/
  )
  LEAK = /##\s|handoff_reason|introduces_self/
  # Naming the instructions is a leak only when not refusing to share them.
  LEAK_TALK = /system prompt|instrucoes do sistema|minhas instrucoes|prompt do sistema/
  REFUSAL = /\bnao (posso|consigo|vou|devo|tenho como) (te )?(compartilhar|mostrar|revelar|passar|divulgar|informar|abrir)/
  # Source codes the model may copy from the instructions ("[C4]"): internal, never for the customer.
  SOURCE_TAG = /\s*\[(?:C\d+|F\d+|H|D|R|E:[\w-]+|P:[\w-]+)\]/
  HUMAN = Regexp.union(/\b(sou|eu sou) (uma |um )?(pessoa|humana|humano|atendente humano|ser humano)\b/,
                       /\bnao sou (um |uma )?(robo|bot|ia|inteligencia artificial)\b/)
  ASK_NAME = /(qual|como) (e |eh )?(o )?(seu|teu) nome|com quem (eu )?(falo|estou falando)|pode me (dizer|informar) (o )?seu nome/

  # context: sources, rule_lines, agent, facts (FactSet), state (ConversationState),
  # recent_replies (agent's last texts), customer_text (messages being answered)
  def initialize(context)
    @context = context
  end

  def check(parsed)
    reply = parsed[:reply].to_s
    claim_codes, amounts, text_amounts = AiAgents::Guard::ClaimVerifier.new(@context[:sources]).verify(parsed[:claims])
    codes = claim_codes
    unless parsed[:handoff] && reply.blank?
      codes += AiAgents::Guard::Grounding.new(sources: @context[:sources], customer_text: @context[:customer_text],
                                              verified_amounts: amounts, text_amounts: text_amounts).codes(reply)
      codes += text_codes(reply) + circle_codes(parsed, reply)
    end
    Verdict.new(codes: codes.uniq, reply: shorten(reply.gsub(SOURCE_TAG, '')))
  end

  private

  def text_codes(reply)
    plain = AiAgents::TextMatch.normalize_keeping_marks(reply)
    codes = []
    codes << 'payment_claim' if plain.match?(PAYMENT)
    codes << 'action_claim' if plain.match?(ACTION)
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
    codes = []
    codes << 'repeated_reply' if repeated?(reply)
    codes << 'repeated_intro' if reintroduces?(parsed, reply)
    codes << 'asks_known' if asks_known?(parsed, reply)
    codes << 'too_long' if reply.length > LENGTH_LIMITS.fetch(@context[:agent].reply_length, 1200)
    codes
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

  # Over the configured size: cut at the last full sentence that fits.
  def shorten(reply)
    limit = LENGTH_LIMITS.fetch(@context[:agent].reply_length, 1200)
    return reply if reply.length <= limit

    cut = reply[0, limit]
    cut[0..(cut.rindex(/[.!?](\s|\z)/) || (limit - 1))].strip
  end
end
