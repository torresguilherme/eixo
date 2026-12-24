# The model pointed at the neighbour of the right value: the price of another quantity, the day
# rate where the week is the most that is charged, the code of another percentage. When the
# company's words leave a single right one, EIXO uses it, and everything is checked again.
class AiAgents::Commerce::Correction
  # reply: the percentages it states say which one was meant.
  def initialize(values, reply)
    @values = values
    @reply = reply.to_s
  end

  # The request with the changes, or nil when there is nothing certain to change.
  def apply(request, quote)
    fixes = quote.problems.map(&:fix)
    return with_percentages(request) if fixes.none?

    return if fixes.any? { |fix| fix.nil? || told?(fix) }

    request.merge(lines: request[:lines].map { |line| change(line, fixes) })
  end

  private

  def change(line, fixes)
    fix = fixes.find { |other| other[:from] == line[:value] }
    fix ? line.merge(fix.except(:from), { floor: nil }) : line
  end

  # "Cada kit sai por R$ 9,00": with the wrong price in the text, the model writes it again. The
  # day rate beside the week that caps it is no mistake.
  def told?(fix)
    return false if fix[:quantity]

    stated = AiAgents::Guard::Money.scan(@reply).pluck(:amount)
    wrong, right = [fix[:from], fix[:value]].map { |code| stated.any? { |amount| AiAgents::Guard::Money.same?(amount, @values[code].amount) } }
    wrong && !right
  end

  # "Com os 12% de desconto", and the code of another percentage.
  def with_percentages(request)
    codes = request[:lines].flat_map { |line| line[:adjust] }.uniq
    wrong = codes.reject { |code| stated?(@values[code]) }
    meant = stated.map(&:code) - codes
    replace(request, wrong.first, meant.first) if wrong.one? && meant.one?
  end

  def replace(request, wrong, right)
    request.merge(lines: request[:lines].map { |line| line.merge(adjust: line[:adjust].map { |code| code == wrong ? right : code }) })
  end

  def stated
    # The parts a long text is read in may repeat a sentence.
    @values.all.select { |value| stated?(value) }.uniq { |value| [value.amount, value.clause] }
  end

  def stated?(value)
    value&.percent? && percentages.include?(value.amount)
  end

  def percentages
    @percentages ||= @reply.scan(/(\d{1,3}(?:[.,]\d+)?)\s?%/).flatten.map { |number| number.tr(',', '.').to_d / 100 } +
                     (@reply.match?(/\bmetade\b/i) ? [BigDecimal('0.5')] : [])
  end
end
