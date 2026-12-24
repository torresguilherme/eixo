# "10 a 29 peças", "Peso: acima de 10 kg até 25 kg", "7 noites ou mais", "de 5 a 10 anos".
class AiAgents::Commerce::Conditions::Amounts
  Problem = AiAgents::Commerce::Conditions::Problem
  # "A partir de R$ 200" is a condition; "R$ 7 cada" is the value itself.
  OWN_AMOUNT = /(?<!de |que |a )r\$\s?\d[\d.,]*(?=\s(?!em diante))/
  OLDEST = 120
  MEASURE = 'medida'.freeze

  def initialize(kase)
    @case = kase
  end

  def problem(value, line, lines)
    ranges = ranges(value)
    wrong = ranges.find { |range| !fits?(range, line, lines) }
    return refused(wrong, value) if wrong

    unknown = ranges.any? { |range| unmeasured?(range, line, value) }
    unknown ? Problem.of(:unsure, MEASURE, value) : other_measure(value, line, lines)
  end

  # "Peso: até 25 kg", in another column of the row.
  def other_measure(value, line, lines)
    Problem.of(:misfit, MEASURE, value) if row_ranges(value).any? { |range| measured(range, line).any? && !fits?(range, line, lines) }
  end

  # The quantities a value is written for: its column for a cell, else its sentence.
  def ranges(value)
    own = own_range(value)
    return [own] if own

    text = value.scope.gsub(OWN_AMOUNT, ' ')
    text.split(/[;(]/).filter_map { |part| AiAgents::Commerce::AmountRange.in(part) }
  end

  # Written for a quantity of goods, and this is it. "Pet de até 10 kg", outside of a table, is no
  # quantity of what is being bought.
  def made_for?(value, line, lines)
    ranges = ranges(value)
    ranges.any? && ranges.none? { |range| of_no_goods?(range, value) } && ranges.all? { |range| fits?(range, line, lines) }
  end

  # A quantity or a period, of goods or of time, that the calculation gets to.
  def reached?(value, line, lines)
    ranges = ranges(value)
    ranges.any? && ranges.all? { |range| counts?(range, line) && numbers_for(range, line, lines).any? { |number| range.cover?(number) } }
  end

  # A percentage for an age, and somebody coming has it.
  def for_an_age?(value)
    ranges = ranges(value)
    ranges.any? && ranges.all?(&:age?) && @case.ages.any? { |age| ranges.all? { |range| range.cover?(age) } }
  end

  private

  def of_no_goods?(range, value)
    range.time? || range.money? || ((range.measure? || range.age?) && value.header.nil?)
  end

  # In a sentence with several amounts, the range written for this one.
  def own_range(value)
    return if value.header || value.name || value.part.nil? || value.part == value.clause

    AiAgents::Commerce::AmountRange.in(AiAgents::TextMatch.normalize_keeping_marks(value.part).gsub(OWN_AMOUNT, ' '))
  end

  # "Até 10 kg", and nobody said the weight nor the name the company gives to that size.
  def unmeasured?(range, line, value)
    return false unless range.measure? && value.header && measured(range, line).empty?
    return false if @case.numbers.any? { |number| range.cover?(number) && number > 1 }

    !AiAgents::TextMatch.stems(value.header).intersect?(AiAgents::TextMatch.stems(@case.said))
  end

  # A range of time, or of this very thing: "3 edredons ou mais" says nothing of a weight.
  def counts?(range, line)
    return false if range.age? || range.measure? || range.money?

    range.time? || range.unit.nil? || line.stems.include?(range.unit[0, 5]) || range.unit == 'pessoa'
  end

  def refused(range, value)
    unknown = range.age? && @case.numbers.none? { |number| number < OLDEST }
    unknown ? Problem.of(:unsure, 'idade', value) : Problem.of(:misfit, 'quantidade', value)
  end

  # The other cells of the row that are not prices.
  def row_ranges(value)
    Array(value.row).reject { |header, cell| header == value.header || cell.to_s.include?('R$') }
                    .filter_map { |_, cell| AiAgents::Commerce::AmountRange.in(AiAgents::TextMatch.normalize_keeping_marks(cell)) }
  end

  def fits?(range, line, lines)
    numbers = numbers_for(range, line, lines)
    numbers.empty? || numbers.any? { |number| range.cover?(number) }
  end

  def numbers_for(range, line, lines)
    return [lines.sum(&:gross)] if range.money?
    return periods(range, line) if range.time?
    return measured(range, line) | @case.numbers if range.age?

    goods(range, counted(line, lines), line)
  end

  # "Até 25 kg" is the weight the customer said, unless the goods themselves are sold by it.
  def goods(range, count, line)
    return count if !range.measure? || @case.in_unit(range.unit).intersect?(count)

    measured(range, line)
  end

  def periods(range, line)
    counted = [line.times, line.quantity].select { |number| number > 1 }
    return counted if counted.any? || @case.days.nil?

    [@case.days / AiAgents::Commerce::Case::PERIODS.fetch(range.unit, 1)]
  end

  def measured(range, line)
    return [] if range.unit.nil?

    @case.in_unit(range.unit, line.item).presence || @case.in_unit(range.unit)
  end

  # All the lines at that price or with that percentage together. A fee is one, and its range is
  # of the goods it goes with.
  def counted(line, lines)
    same, others = lines.partition { |other| together?(line, other) }.map { |part| part.map(&:quantity) }
    return [same.sum] if same.sum > 1

    others.select { |number| number > 1 }.presence || [same.sum]
  end

  def together?(line, other)
    other.price == line.price || line.adjust.intersect?(other.adjust)
  end
end
