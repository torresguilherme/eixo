# What is charged besides the products: fees and freight. Returns the sum.
class CommercialRules::Extras
  def initialize(rules, situation, ledger)
    @fees = rules.select { |rule| rule.kind == 'fee' }
    @freights = rules.select { |rule| rule.kind == 'freight' }
    @situation = situation
    @ledger = ledger
  end

  def perform(lines)
    @lines = lines
    fees + freight
  end

  def freight_registered?
    @freights.any?
  end

  private

  def check(rule)
    line = covered(rule).max_by(&:times)
    CommercialRules::ConditionCheck.new(rule, @situation, item: line&.item, measures: CommercialRules::Measure.new(rule, @lines)).answer
  end

  def fees
    due = @fees.select { |rule| due?(rule) }
    twice = due.group_by { |rule| AiAgents::TextMatch.normalize(rule.name) }.values.find(&:many?)
    if twice
      @ledger.conflict('fees', twice)
      due -= twice
    end
    due.sum { |rule| charge(rule, rule.terms['amount'].to_d * count(rule)) }
  end

  def due?(rule)
    answer = check(rule)
    if covered(rule).empty? || answer.no?
      @ledger.note(rule, 'not_applied', answer.field || 'scope')
      return false
    end
    return answer.yes? || unsettled(rule, answer) if rule.terms['required'] || rule.id.in?(@situation.options)

    @ledger.offer(rule)
    false
  end

  def covered(rule)
    @lines.select { |line| rule.covers?(line.product) }
  end

  # Nothing said about delivering: the total goes without it, and says so.
  def unsettled(rule, answer)
    if answer.field == 'delivery'
      @ledger.delivery_open = true
      @ledger.note(rule, 'not_applied', 'delivery_unknown')
      return false
    end
    answer.mixed? ? @ledger.company('crosses_period', name: rule.name) : @ledger.ask(rule, answer.field)
    false
  end

  def count(rule)
    lines = covered(rule)
    { 'unit' => lines.sum(&:quantity), 'time' => lines.map(&:times).max, 'unit_time' => lines.sum { |line| line.quantity * line.times } }
      .fetch(rule.terms['per'], 1)
  end

  def charge(rule, amount, detail: nil)
    @ledger.apply(rule, amount.round(2), detail: detail)
    amount.round(2)
  end

  def freight
    return 0 if @freights.empty? || skip_freight?

    rules = @freights.select { |rule| freight_for?(rule) }
    known = rules.index_with { |rule| row(rule) }.compact
    return no_freight(rules) if known.empty?
    return clash(known.keys) if known.values.map { |found| price_of(found) }.uniq.many?

    deliver(*known.first)
  end

  def clash(rules)
    @ledger.conflict('freight', rules)
    0
  end

  # Picked up by the customer, or nothing said about delivering it.
  def skip_freight?
    unless @situation.delivery?
      reason = @situation.delivery?.nil? ? 'delivery_unknown' : 'pickup'
      return @freights.each { |rule| @ledger.note(rule, 'not_applied', reason) }
    end
    return false if @situation.city

    @ledger.ask(@freights.first, 'city')
    true
  end

  def freight_for?(rule)
    return false if covered(rule).empty?

    answer = check(rule)
    return true if answer.yes?

    answer.no? ? @ledger.note(rule, 'not_applied', answer.field) : unsettled(rule, answer)
    false
  end

  def row(rule)
    place = CommercialRules::ConditionCheck.place(@situation.city)
    rule.terms['rows'].find { |entry| entry['places'].any? { |name| CommercialRules::ConditionCheck.place(name) == place } } ||
      (rule.terms['others'] if rule.terms.dig('others', 'amount').present?)
  end

  def no_freight(rules)
    rules.each { |rule| @ledger.note(rule, 'not_applied', 'city') }
    @ledger.company('no_freight', city: @situation.city) if rules.any?
    0
  end

  def deliver(rule, found)
    minimum = found['minimum'].presence&.to_d
    if minimum && subtotal < minimum
      @ledger.refusal ||= { code: 'delivery_minimum', value: CommercialRules::Ledger.money(minimum), city: @situation.city, name: rule.name }
    end
    amount = price_of(found)
    free = amount.zero? && found['amount'].to_d.positive?
    charge(rule, amount, detail: free ? 'free' : nil)
  end

  # The value that makes it free is a limit, never a charge.
  def price_of(found)
    free_from = found['free_from'].presence
    free = free_from && CommercialRules::Kinds.compare(subtotal, found['free_op'], free_from.to_d)
    free ? 0.to_d : found['amount'].to_d
  end

  def subtotal
    @lines.sum(&:net)
  end
end
