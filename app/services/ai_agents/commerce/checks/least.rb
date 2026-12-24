# "Tapete tem cobrança mínima de 2 m²", "de sexta a domingo são pelo menos 30 pagantes": the least
# the company bills, when the customer wants less. How the reply tells it is up to the model, so
# the calculation is refused with the company's sentence and not changed.
class AiAgents::Commerce::Checks::Least
  MINIMUM = /\bminim[oa]s?\b|\bpelo menos\b|\bequivalente a\b|\bcobrad\w+ como\b/
  # "Obras com menos de 10 m² são cobradas como 10 m²": of the work priced there, not of the goods.
  BILLED_AS = /\bcobrad\w+ como\b/
  # A minimum stay or age is no amount of goods.
  OTHER = /\b(?:idade|anos?|noites?|dias?|horas?|meses|semanas?|estadia|pedido)\b/
  NUMBER = /(?<![\d,.])(\d{1,4})\b(?! ?%| ?h\b)/

  UNIT = /\d+ (pagantes|participantes|convidados)\b/
  Least = Struct.new(:number, :unit, :sentence, :paragraph)

  def initialize(values, kase)
    @values = values
    @case = kase
  end

  def problems(lines)
    goods = lines.select { |line| line.price.source && line.quantity.positive? }
    short = goods.lazy.filter_map { |line| minimums.find { |least| about?(least, line) && counted(least, line, goods) < least.number } }.first
    return [] if short.nil?

    reason = "a empresa cobra no mínimo #{short.number}: use quantity #{short.number} e diga isso ao cliente"
    [AiAgents::Commerce::Conditions::Problem.new(kind: :misfit, written: short.sentence, reason: reason)]
  end

  private

  def minimums
    @minimums ||= @values.texts.flat_map(&:lines).flat_map { |paragraph| minimums_in(paragraph) }
  end

  # "De terça a quinta o evento precisa de pelo menos 20 pagantes. De sexta a domingo são 30":
  # the second sentence goes on with the first.
  def minimums_in(paragraph)
    first = nil
    paragraph.split(/(?<=[.;])\s/).filter_map do |sentence|
      said = plain(sentence)
      first ||= said if said.match?(MINIMUM)
      number = number_in(said) if first && for_this_case?(said)
      Least.new(number, "#{first} #{said}"[UNIT, 1], sentence.strip, paragraph) if number
    end
  end

  # An amount of money after the word is a minimum charge (Values::FLOOR).
  def number_in(said)
    if said.match?(MINIMUM)
      said[/(?:minim\w+|pelo menos|equivalente a|cobrad\w+ como)[^\d$]{0,20}(\d{1,4})\b/, 1]&.to_i
    elsif AiAgents::Commerce::Calendar.weekdays(said).any? && said.exclude?('$')
      said.scan(NUMBER).flatten.last&.to_i
    end
  end

  def for_this_case?(said)
    return false if said.match?(OTHER)

    days = AiAgents::Commerce::Calendar.weekdays(said)
    days.empty? || days.intersect?(@case.weekdays)
  end

  # Whoever the columns of the table count ("40 a 79 pagantes"), or the product by its name.
  def about?(least, line)
    return plain(line.price.header).include?(least.unit) if least.unit

    owner = line.price.owner.first(2)
    return least.paragraph.include?(line.price.line) if owner.empty? || plain(least.sentence).match?(BILLED_AS)

    [least.sentence, least.paragraph].any? { |text| (owner - AiAgents::TextMatch.stems(text)).empty? }
  end

  def counted(least, line, goods)
    same = goods.select { |other| least.unit ? about?(least, other) : other.price.owner == line.price.owner }
    same.sum { |other| other.quantity * other.times }
  end

  def plain(text)
    AiAgents::TextMatch.normalize_keeping_marks(text)
  end
end
