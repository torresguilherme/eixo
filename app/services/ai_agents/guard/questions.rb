# Checks what the reply asks the customer: nothing they already said, nothing they just
# left unanswered, and personal data only after answering.
#
# Who the customer is (name, e-mail, city, company) is one fact, so its key is enough to
# tell a repetition. "What do you need" and "what do you prefer" cover any subject ("à
# noite" does not answer "turma ou particular?"): for these the wording has to repeat.
#
# The wording of a question changes and the subject does not (QuestionSubject): one the
# customer left unanswered in the last turns is not asked again, unless they now want to
# close something that depends on it, and then only once.
#
# Codes: asks_known, repeated_ask, personal_before_answer.
class AiAgents::Guard::Questions
  CODES = %w[asks_known repeated_ask personal_before_answer].freeze
  ASK_NAME = Regexp.union(
    /(qual|como) (e |eh )?(o )?(seu|teu) nome|com quem (eu )?(falo|estou falando)|pode me (dizer|informar) (o )?seu nome/,
    /qual (e |seria )?o nome (completo|d[aeo])/
  )
  IDENTITY_KEYS = %w[name email city company].freeze
  # Personal data never needed to answer a question.
  PERSONAL_KEYS = %w[name email].freeze
  # The customer asked something or asked for something.
  CUSTOMER_ASKS = /\?|\b(quanto|quantos|quantas|qual|quais|como|onde|quando|tem|tens|voces|vcs|ces|pode|podem|aceita|aceitam|
                    entrega|entregam|faz|fazem|vende|vendem|queria|quero|gostaria|preciso|orcamento)\b/x
  SAME_QUESTION = 0.8
  # Wants to go ahead: what is missing for it may be asked a second time.
  GOING_AHEAD = Regexp.union(
    /\b(?:quero|vou|pode|vamos|bora|gostaria de|como faco para)\b.{0,20}\b(?:comprar|levar|fechar|reservar|pedir|encomendar)\b/,
    /\b(?:quero|vou|pode|vamos|bora|gostaria de|como faco para)\b.{0,20}\b(?:marcar|agendar|contratar|matricul\w+)\b/,
    /\b(?:fechado|pode ser|vou querer)\b/
  )
  # Did not understand what was asked.
  LOST = /\b(?:como assim|nao entendi|qual a diferenca|o que e isso|explica)\b/

  # The reply without what it asks: the last resort when only a question is wrong.
  def self.strip(reply)
    split(reply).reject { |sentence| sentence.strip.end_with?('?') || AiAgents::TextMatch.normalize(sentence).match?(ASK_NAME) }.join.strip
  end

  def self.split(reply)
    reply.to_s.split(/(?<=[.!?\n])(?=\s)|(?<=\p{Extended_Pictographic})(?=\s+\p{Lu})/)
  end

  def self.subjects(reply)
    split(reply).select { |sentence| sentence.strip.end_with?('?') }.map { |sentence| AiAgents::Guard::QuestionSubject.of(sentence) }
  end

  def initialize(facts:, state:, customer_text:, recent_replies:)
    @facts = facts
    @state = state
    @customer_text = customer_text
    @last_reply = Array(recent_replies).last
  end

  def codes(parsed, reply)
    keys = asking(parsed, reply)
    insisted = insists?(reply)
    { 'asks_known' => (keys & IDENTITY_KEYS).any? { |key| @facts.known?(key) },
      'repeated_ask' => (keys & IDENTITY_KEYS).intersect?(@state.last_asks) || same_question?(reply) || insisted,
      'personal_before_answer' => personal_first?(parsed, reply, keys) }.compact_blank.keys
  end

  def asking(parsed, reply)
    keys = Array(parsed[:asks])
    keys += ['name'] if AiAgents::TextMatch.normalize(reply).match?(ASK_NAME)
    keys.uniq
  end

  private

  # Asks for the name or e-mail while the customer's question goes unanswered: no company
  # information in the reply, nothing left to the team and no handover.
  def personal_first?(parsed, reply, keys)
    return false if parsed[:handoff] || !keys.intersect?(PERSONAL_KEYS)
    # The total they asked for, with nothing worked out.
    return true if parsed[:settlement]&.owed?
    return false if parsed[:claims].present?
    return false if AiAgents::TeamPromise.leaves_to_team?(reply)

    AiAgents::TextMatch.normalize_keeping_marks(@customer_text).match?(CUSTOMER_ASKS)
  end

  def insists?(reply)
    plain = AiAgents::TextMatch.normalize(@customer_text)
    return false if plain.match?(LOST)

    self.class.subjects(reply).any? do |subject|
      # An offer to go ahead is not a request for information: it may be made twice.
      allowed = subject['piece'].in?(%w[go_on anything_else]) || plain.match?(GOING_AHEAD) ? 2 : 1
      @state.open_questions.count { |asked| AiAgents::Guard::QuestionSubject.same?(asked, subject) } >= allowed
    end
  end

  def same_question?(reply)
    asked = questions(@last_reply)
    questions(reply).any? { |words| asked.any? { |before| (before & words).size >= SAME_QUESTION * [before.size, words.size].max } }
  end

  # The content words of each question.
  def questions(text)
    self.class.split(text).select { |sentence| sentence.strip.end_with?('?') }
        .map { |sentence| AiAgents::TextMatch.content_tokens(sentence).uniq }.reject { |words| words.size < 2 }
  end
end
