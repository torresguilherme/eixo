# The calculation behind a total the model wrote by itself. It is looked for among the values of
# the company and the numbers of the customer, and it only counts when it goes through every
# check a calculation the model asks for does (AiAgents::Commerce::Quote). The amount of the
# model is never a source: with no such calculation, the total is refused.
class AiAgents::Commerce::Recovery
  MAX_VALUES = 12
  MAX_LINES = 120
  MAX_TRIES = 12

  # check: turns the lines of a calculation into a quote.
  def initialize(values:, kase:, reply:, &check)
    @values = values
    @case = kase
    @reply = reply.to_s
    @check = check
  end

  # The quote that gives this amount, or nil.
  def find(amount)
    tried = combinations(amount).first(MAX_TRIES)
    tried.each do |lines|
      quote = @check.call(lines)
      return quote if quote.ok?
    end
    nil
  end

  private

  # One line, then two, then three, whose totals add up to the amount.
  def combinations(amount)
    wanted = cents(amount)
    singles = Array(by_total[wanted]).zip
    pairs = lines.flat_map { |line| Array(by_total[wanted - cents(total(line))]).map { |other| [line, other] } }
    distinct(singles + (pairs + triples(wanted)).reject { |lines| same_value?(lines) || !shown?(lines) })
  end

  def triples(wanted)
    main = lines.first(MAX_LINES / 3)
    main.combination(2).reject { |pair| same_value?(pair) }.flat_map do |pair|
      Array(by_total[wanted - pair.sum { |line| cents(total(line)) }]).map { |third| [*pair, third] }
    end
  end

  # More than one line is only what the reply itself shows: the price or the amount of each.
  def shown?(lines)
    lines.all? { |line| [@values[line[:value]].amount, total(line), total(line.merge(adjust: []))].any? { |amount| stated.include?(cents(amount)) } }
  end

  def stated
    @stated ||= AiAgents::Guard::Money.scan(@reply).map { |found| cents(found[:amount]) }
  end

  def distinct(found)
    found.uniq { |lines| lines.map(&:to_s).sort }
  end

  # The same price twice is one line with another quantity, unless a percentage tells them apart.
  def same_value?(lines)
    lines.map { |line| [line[:value], line[:adjust]] }.uniq.size < lines.size
  end

  def by_total
    @by_total ||= lines.group_by { |line| cents(total(line)) }
  end

  def total(line)
    AiAgents::Commerce::LineReader.new(@values, {}).read(line).total
  end

  def cents(amount)
    (amount.to_d * 100).round
  end

  def lines
    @lines ||= named_values.flat_map do |value|
      counts.to_a.product(adjustments).map do |(quantity, times), adjust|
        { item: name_of(value), value: value.code, quantity: quantity, times: times, adjust: adjust, floor: nil }
      end
    end
  end

  # Prices of what the customer or the reply names, the ones that share most words first.
  def named_values
    talk = AiAgents::TextMatch.stems([@case.said, @reply].join(' '))
    scored = @values.all.select(&:price?).map { |value| [value, (AiAgents::TextMatch.stems(value.about) & talk).size] }
    scored.select { |_, score| score.positive? }.sort_by { |_, score| -score }.first(MAX_VALUES).map(&:first)
  end

  # What the customer said or the reply counts, how many days, and one of it. Whether the number is
  # the customer's is checked afterwards.
  def counts
    days = @case.days
    numbers = ([1.to_d] + @case.numbers.last(4) + @case.numbers(@reply).first(6)).uniq.select { |number| number.positive? && number < 10_000 }
    pairs = numbers.map { |number| [number, 1.to_d] }
    pairs += (numbers - [days]).map { |number| [number, days] } if days.to_i > 1
    pairs
  end

  # Only percentages the reply itself says it used.
  def adjustments
    said = @reply.scan(/(\d{1,3}(?:[.,]\d+)?)\s?%/).flatten.map { |number| number.tr(',', '.').to_d / 100 }
    said << BigDecimal('0.5') if AiAgents::TextMatch.normalize(@reply).match?(/\bmetade\b/)
    used = @values.all.select { |value| value.percent? && said.include?(value.amount) }.first(3).map(&:code)
    [[], *used.zip]
  end

  def name_of(value)
    [value.name || value.subject || value.heading, value.clause].compact.join(' ').truncate(120)
  end
end
