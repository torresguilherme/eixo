# Surcharges and discounts on the products. The order is always the same: surcharges over the
# price, then discounts over what is charged with them, never one discount over another.
class CommercialRules::Adjusting
  def initialize(rules, situation, ledger)
    @surcharges = rules.select { |rule| rule.kind == 'surcharge' }
    @discounts = rules.select { |rule| rule.kind == 'discount' }
    @situation = situation
    @ledger = ledger
  end

  # Returns the discounts of the order, already spread in the lines.
  def perform(lines)
    @lines = lines
    @surcharges.each { |rule| surcharge(rule) }
    discount
  end

  private

  def holds?(rule, line)
    answer = CommercialRules::ConditionCheck.new(rule, @situation, item: line.item,
                                                                   measures: CommercialRules::Measure.new(rule, @lines, line)).answer
    return true if answer.yes?

    unsettled(rule, answer)
    false
  end

  # What may be added stops the total; what may be taken off only goes with it as a possibility.
  def unsettled(rule, answer)
    return @ledger.note(rule, 'not_applied', answer.field) if answer.no?
    return @ledger.company('crosses_period', name: rule.name) && @ledger.note(rule, 'unknown', 'crosses_period') if answer.mixed?

    rule.kind == 'discount' ? @ledger.maybe(rule, answer.field) : @ledger.ask(rule, answer.field)
  end

  def surcharge(rule)
    lines = @lines.select { |line| rule.covers?(line.product) && holds?(rule, line) }
    return @ledger.note(rule, 'not_applied', 'scope') if lines.empty?

    amounts = lines.each_with_index.to_h { |line, index| [line, value(rule, line, line.base, first: index.zero?)] }
    amounts.each { |line, amount| line.surcharges += amount }
    @ledger.apply(rule, amounts.values.sum)
  end

  # rule.terms: percent of the price, or an amount for each unit, each day or the order.
  def value(rule, line, over, first:)
    percent, amount = rule.terms.values_at('percent', 'amount')
    return (over * percent.to_d / 100).round(2) if percent.present?

    count = { 'unit' => line.quantity, 'time' => line.times, 'unit_time' => line.quantity * line.times }.fetch(rule.terms['per'], first ? 1 : 0)
    (amount.to_d * count).round(2)
  end

  def discount
    found = @discounts.filter_map do |rule|
      lines = @lines.select { |line| rule.covers?(line.product) && holds?(rule, line) }
      @ledger.note(rule, 'not_applied', 'scope') if lines.empty?
      [rule, shares(rule, lines)] if lines.any?
    end
    chosen = choose(found)
    chosen.each { |rule, shares| take(rule, shares) }
  end

  # { line => amount }
  def shares(rule, lines)
    lines.each_with_index.to_h do |line, index|
      amount = value(rule, line, over(rule, line), first: index.zero?)
      [line, [amount, line.charged].min]
    end
  end

  # "Da segunda diária em diante, metade": only what comes after counts.
  def over(rule, line)
    after = rule.terms['after_times'].to_i
    after.positive? ? line.charged * [line.times - after, 0].max / line.times : line.charged
  end

  # Discounts on the same product: added up, only the best, or a decision of the team, as the
  # company answered in each one.
  def choose(found)
    return found unless together?(found)

    rules = found.map(&:first)
    return @ledger.conflict('discounts', rules) && [] if rules.any? { |rule| rule.terms['combine'] == 'team' }

    best_of(found)
  end

  # Those that add up go together; each of the others stands alone.
  def best_of(found)
    alone, added = found.partition { |rule, _| rule.terms['combine'] == 'best' }
    ways = alone.zip << added
    best = ways.max_by { |group| worth(group) }
    (found - best).each { |entry| @ledger.note(entry.first, 'not_applied', 'better_discount') }
    best
  end

  def worth(group)
    group.sum { |_, shares| shares.values.sum }
  end

  def together?(found)
    found.combination(2).any? { |one, other| one.last.keys.intersect?(other.last.keys) }
  end

  def take(rule, shares)
    taken = shares.sum do |line, amount|
      amount = [amount, line.net].min
      line.discounts += amount
      amount
    end
    taken.positive? ? @ledger.apply(rule, -taken) : @ledger.note(rule, 'not_applied', 'nothing_to_discount')
  end
end
