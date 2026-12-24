# Amounts of a reply that did not come from the calculations of EIXO. An amount is either
# written by the company, said by the customer, or worked out here; one the model worked out by
# itself is none of them, however right it looks.
class AiAgents::Commerce::Bypass
  SENTENCE_END = /(?<=[!?\n])|(?<=\.)(?!\d)/
  WHOLE = /\b(?:total|ao todo|tudo|somando|junt[oa]s?|fica(?:m|ria|riam)?|sa(?:i|em)|dao?|custa(?:m)?|sera|serao)\b/
  EACH = %r{\b(?:cada|por|a unidade|unitario|a diaria|a hora|o metro|o quilo|a partir)\b|/}
  INSTALMENTS = /(\d{1,2})\s?(?:x|vezes|parcelas)\b/i
  APART = /\b(?:diferenca|economi\w+|a (?:mais|menos)|mais (?:car[oa]|barat[oa]))\b/
  DENIED = /\b(?:nao|antes|em vez de|era|errei|errado|desatualizad\w+|mudou)\b/

  # written: amounts of the company and of the customer; proven: worked out by EIXO.
  def initialize(values:, kase:, written:, proven:, last_reply: '')
    @values = values
    @case = kase
    @written = written
    @proven = proven
    @last = amounts(last_reply)
    @need = AiAgents::Commerce::Need.new(values: values, kase: kase)
  end

  # Every amount with no origin.
  def unproven(text)
    @shown = amounts(text).select { |amount| known?(amount) }.uniq
    AiAgents::Guard::Money.scan(text).reject { |found| known?(found[:amount]) || explained?(found) }.pluck(:amount).uniq
  end

  # The price of one given as what the whole costs: "4 noites ficam R$ 110,00".
  def price_as_total(text)
    return [] unless @need.calculation?

    whole = AiAgents::Guard::Money.scan(text).select { |found| whole?(found) && !fee?(found) }
    wrong = whole.reject { |found| in?(@proven, found[:amount]) || whole_price?(found[:amount]) }
    wrong.pluck(:amount).uniq
  end

  private

  def known?(amount)
    in?(@written, amount) || in?(@proven, amount)
  end

  def explained?(found)
    taken_back?(found) || instalment?(found) || each_of_package?(found[:amount]) || difference?(found)
  end

  # "A entrega fica R$ 45,00": one, however many the goods are.
  def fee?(found)
    AiAgents::TextMatch.normalize(found[:before].split(SENTENCE_END).last).match?(AiAgents::Commerce::Charges::FEE)
  end

  # "3x de R$ 60,00": a part of an amount that checks out.
  def instalment?(found)
    counts = found[:before].last(30).scan(INSTALMENTS).flatten.map(&:to_i).select(&:positive?)
    counts.product(@proven + @written).any? { |count, whole| close?(whole / count, found[:amount]) && instalments.allow?(whole, count) }
  end

  def instalments
    @instalments ||= AiAgents::Commerce::Instalments.new(@values.texts)
  end

  # "R$ 55,00 cada diária", of the package with eight.
  def each_of_package?(amount)
    @values.all.select(&:price?).any? do |value|
      counts = @case.counts([value.name, value.subject].join(' ')).map(&:first).select { |count| count > 1 }
      counts.any? { |count| close?(value.amount / count, amount) }
    end
  end

  # Between two amounts of the reply that check out.
  def difference?(found)
    return false unless AiAgents::TextMatch.normalize(sentence(found)).match?(APART)

    @shown.combination(2).any? { |a, b| close?((a - b).abs, found[:amount]) }
  end

  def close?(one, other)
    (one - other).abs <= BigDecimal('0.01')
  end

  # "O preço é R$ 1.990,00, e não R$ 1.890,00 como eu disse."
  def taken_back?(found)
    in?(@last, found[:amount]) && AiAgents::TextMatch.normalize(sentence(found)).match?(DENIED)
  end

  # The words up to the amount say it is all of it, and nothing after says "each".
  def whole?(found)
    before = AiAgents::TextMatch.normalize(found[:before].split(SENTENCE_END).last.to_s.split(AiAgents::Guard::Money::PATTERN).last)
    after = AiAgents::TextMatch.normalize_keeping_marks(found[:after].split(SENTENCE_END).first.to_s[0, 30])
    before.match?(WHOLE) && !before.match?(EACH) && !after.match?(EACH)
  end

  # "Pacote com 8 diárias: R$ 440", "Semana: R$ 310", or a price for the group.
  def whole_price?(amount)
    same = @values.all.select { |value| !value.percent? && AiAgents::Guard::Money.same?(value.amount, amount) }
    return true if same.empty?

    same.any? { |value| names_the_count?(value) || one_of_it?(value) }
  end

  def names_the_count?(value)
    numbers = @need.counted.map(&:first) + [@case.days].compact
    period = AiAgents::Commerce::Checks::Duration.unit(value)
    (period && period == @case.days) || @case.counts([value.name, value.subject, value.header].join(' ')).map(&:first).intersect?(numbers)
  end

  # Not what the customer wants several of, or for several days.
  def one_of_it?(value)
    return false if AiAgents::Commerce::Checks::Duration.unit(value) && @case.days.to_i > 1

    !AiAgents::TextMatch.stems(value.about).intersect?(@need.counted.map { |_, word| word[0, 5] })
  end

  def sentence(found)
    "#{found[:before].split(SENTENCE_END).last} #{found[:after].split(SENTENCE_END).first}"
  end

  def amounts(text)
    AiAgents::Guard::Money.scan(text).pluck(:amount)
  end

  def in?(list, amount)
    list.any? { |other| AiAgents::Guard::Money.same?(amount, other) }
  end
end
