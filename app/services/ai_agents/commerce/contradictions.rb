# What the words of the reply say about a calculation that is right: a fee called free beside a
# total that charges it, or the amount of several given as the price of each.
class AiAgents::Commerce::Contradictions
  FEES = 'transporte|frete|entrega|matricula|taxa|deslocamento'.freeze
  WAIVED = /\b(#{FEES})\b[^.!?]{0,40}\b(?:gratis|gratuit[oa]|de graca|sem custo|por nossa conta|isent[oa])\b/
  # Names of one and the same fee.
  DELIVERY = AiAgents::TextMatch.stems('transporte frete entrega deslocamento').freeze
  CONDITIONAL = /\b(?:nao|so|somente|apenas|se|caso|a partir|acima|para quem|quando)\b/
  DISCOUNTED = /\b(?:ja |agora )?com (?:o |os |seu |o seu |um )?(?:\d+ (?:de )?)?descontos?\b(?! (?:no|na|se|para quem|a partir|de \d+ a \d+)\b)/
  PERSON = 'pessoa|adulto|crianca|aluno|peca|unidade|dia|noite|mes'.freeze
  EACH = /\A\s*(?:(?:para |por )?cada\b|por (?:#{PERSON})\b|(?:per|each) (?:adult|person|child|night|day)\b|each\b)/

  # "A mensalidade de R$ 150, mais a matrícula de R$ 90, totalizando R$ 335".
  MORE = /\bmais\b|\+/
  SUM = /\b(?:somando|soma|totalizando)\b/

  def initialize(quotes)
    @lines = quotes.flat_map(&:lines)
    @totals = quotes.map(&:total)
  end

  def any?(text)
    waives_what_it_charges?(text) || each_misstated?(text) || discount_not_given?(text) || other_parts?(text)
  end

  private

  def waives_what_it_charges?(text)
    text.split(/(?<=[.!?\n;])\s/).any? do |sentence|
      plain = AiAgents::TextMatch.normalize(sentence)
      fee = plain[WAIVED, 1]
      fee && !plain.match?(CONDITIONAL) && charged?(fee)
    end
  end

  # "As mudas com o desconto saem por R$ 360,00", which is the full price.
  def discount_not_given?(text)
    return false if @lines.empty? || @lines.flat_map(&:discounts).any?

    text.split(/(?<=[.!?\n;])\s/).any? do |sentence|
      AiAgents::TextMatch.normalize(sentence).match?(DISCOUNTED) &&
        AiAgents::Guard::Money.scan(sentence).any? { |found| in?(of_several, found[:amount]) }
    end
  end

  # The amounts said to make up a total are not the ones in it, nor add up to it.
  def other_parts?(text)
    text.split(/(?<=[.!?\n;])\s/).any? do |sentence|
      total, parts = AiAgents::Guard::Money.scan(sentence).pluck(:amount).partition { |amount| in?(@totals, amount) }
      total.any? && sum?(sentence) && !made_of?(total, parts)
    end
  end

  def made_of?(total, parts)
    parts.size < 2 || in?(total, parts.sum) || parts.all? { |amount| in?(of_several + of_one, amount) }
  end

  def sum?(sentence)
    [MORE, SUM].all? { |pattern| AiAgents::TextMatch.normalize_keeping_marks(sentence).match?(pattern) }
  end

  def charged?(fee)
    names = AiAgents::TextMatch.stems(fee)
    names |= DELIVERY if names.intersect?(DELIVERY)
    @lines.any? do |line|
      line.total.positive? && (line.stems | AiAgents::TextMatch.stems([line.price.header, line.price.heading].join(' '))).intersect?(names)
    end
  end

  def each_misstated?(text)
    AiAgents::Guard::Money.scan(text).any? do |found|
      AiAgents::TextMatch.normalize(found[:after].to_s[0, 30]).match?(EACH) && in?(of_several - of_one, found[:amount])
    end
  end

  def of_several
    @lines.map(&:total) + @totals
  end

  def of_one
    @lines.flat_map { |line| [line.price.amount, line.unit_total] }
  end

  def in?(list, amount)
    list.any? { |other| AiAgents::Guard::Money.same?(other, amount) }
  end
end
