# "Funciona no celular?" — "Funciona sim, pode usar tranquilo": a yes that cites nothing.
# When the customer asks a yes-or-no question about the company and the reply affirms it,
# a source has to back it: one the reply cites, or a company text about what was asked.
#
# Code: unverified_claim.
class AiAgents::Guard::Affirmations
  include AiAgents::Guard::Statements

  OPEN_QUESTION = /\b(?:qual|quais|quant[oa]s?|quando|onde|como|quem|que|oq|qto|qnto|porque|por que)\b/
  # "E a torta?" goes on with the question before it.
  FOLLOW_UP = /\Ae (?:a|o|as|os|de|da|do|pra|para|se)\b/
  # Asks whether the company has or does it: what matters is the thing.
  OFFERS = %w[fazem vende traba aceit atend entre possi conse gosta quero queri voces deixa].freeze
  # About the conversation itself, which the agent does know.
  CONVERSATION = /\b(?:lembra\w*|robo|bot|ia|humano|
                     (?:posso|pode|poderia)\s(?:te\s|me\s|lhe\s)?(?:chamar|mandar|perguntar|voltar|falar|ajudar|explicar|repetir))\b/x
  NOT_ASKING = Regexp.union(OPEN_QUESTION, FOLLOW_UP, CONVERSATION)
  NOTHING = Regexp.union(DEFERRED, NEGATED)
  YES = /\A(?:(?:oi|ola|opa|claro|bom dia|boa tarde|boa noite)\W+)*sim\b|\b(?!lembro\b|sei\b|sou\b|consigo\b|posso\b|vou\b|mas\b)\w+ sim\b/

  def initialize(sources:, customer_text:)
    @sources = sources.values
    @ids = sources.keys
    questions = standing(customer_text.to_s).lines.flat_map { |line| sentences(line) }.select { |text| yes_or_no?(text) }
    @asked = questions.map { |text| stems(text) }.compact_blank
  end

  def codes(reply, claims)
    unbacked = @asked.reject { |asked| written?(asked) }
    return [] if unbacked.empty? || cited?(claims)

    affirms?(reply, unbacked) ? ['unverified_claim'] : []
  end

  private

  def affirms?(reply, unbacked)
    stated(reply).any? { |sentence| says_yes?(sentence, unbacked) || unbacked.any? { |asked| says_back?(sentence, asked) } }
  end

  def stated(reply)
    sentences(reply).reject { |sentence| sentence.end_with?('?') || sentence.match?(NOTHING) }
  end

  def yes_or_no?(text)
    text.include?('?') && !text.match?(NOT_ASKING)
  end

  # With several questions, a yes may be to the one the company answers.
  def says_yes?(sentence, unbacked)
    unbacked.size == @asked.size && sentence.match?(YES)
  end

  def says_back?(sentence, asked)
    asked.size > 1 && (asked - stems(sentence)).empty?
  end

  def cited?(claims)
    Array(claims).any? { |claim| @ids.include?(claim[:source].to_s.delete('[]').strip) }
  end

  def written?(asked)
    @sources.any? do |source|
      source.text.to_s.split(/[.;\n]/).any? { |line| (asked - stems("#{source.title} #{source.name} #{line}")).empty? }
    end
  end

  def stems(text)
    AiAgents::TextMatch.content_tokens(text).select { |word| word.length > 3 }.map { |word| word[0, 5] }.uniq - OFFERS
  end
end
