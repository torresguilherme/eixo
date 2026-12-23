# Checks what the reply asks the customer: nothing they already said, nothing they just
# left unanswered, and personal data only after answering.
#
# Who the customer is (name, e-mail, city, company) is one fact, so its key is enough to
# tell a repetition. "What do you need" and "what do you prefer" cover any subject ("à
# noite" does not answer "turma ou particular?"): for these the wording has to repeat.
#
# Codes: asks_known, repeated_ask, personal_before_answer.
class AiAgents::Guard::Questions
  CODES = %w[asks_known repeated_ask personal_before_answer].freeze
  ASK_NAME = /(qual|como) (e |eh )?(o )?(seu|teu) nome|com quem (eu )?(falo|estou falando)|pode me (dizer|informar) (o )?seu nome/
  IDENTITY_KEYS = %w[name email city company].freeze
  # Personal data never needed to answer a question.
  PERSONAL_KEYS = %w[name email].freeze
  # The customer asked something or asked for something.
  CUSTOMER_ASKS = /\?|\b(quanto|quantos|quantas|qual|quais|como|onde|quando|tem|tens|voces|vcs|ces|pode|podem|aceita|aceitam|
                    entrega|entregam|faz|fazem|vende|vendem|queria|quero|gostaria|preciso|orcamento)\b/x
  SAME_QUESTION = 0.8

  # The reply without what it asks: the last resort when only a question is wrong.
  def self.strip(reply)
    split(reply).reject { |sentence| sentence.strip.end_with?('?') || AiAgents::TextMatch.normalize(sentence).match?(ASK_NAME) }.join.strip
  end

  def self.split(reply)
    reply.to_s.split(/(?<=[.!?\n])(?=\s)/)
  end

  def initialize(facts:, state:, customer_text:, recent_replies:)
    @facts = facts
    @state = state
    @customer_text = customer_text
    @last_reply = Array(recent_replies).last
  end

  def codes(parsed, reply)
    keys = asking(parsed, reply)
    { 'asks_known' => (keys & IDENTITY_KEYS).any? { |key| @facts.known?(key) },
      'repeated_ask' => (keys & IDENTITY_KEYS).intersect?(@state.last_asks) || same_question?(reply),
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
    return false if parsed[:handoff] || parsed[:claims].present? || !keys.intersect?(PERSONAL_KEYS)
    return false if AiAgents::TeamPromise.leaves_to_team?(reply)

    AiAgents::TextMatch.normalize_keeping_marks(@customer_text).match?(CUSTOMER_ASKS)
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
