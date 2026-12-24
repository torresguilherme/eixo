# The price of each product: the condition of the company that fits it most closely, else the
# price of the catalog. Order of preference, the same for everyone and shown in the simulator:
#
#   1. a condition for the product, then for its category, then for everything;
#   2. at the same level, the one with more circumstances (a sale on Saturdays over the usual price);
#   3. still tied with different prices: a conflict, for the company to solve.
class CommercialRules::Pricing
  include CommercialRules::PriceCheck

  def initialize(rules, situation, ledger)
    @rules = rules
    @situation = situation
    @ledger = ledger
  end

  # lines: all of them, for conditions that count the products together.
  def perform(lines)
    @lines = lines
    lines.each { |line| catch(:unpriced) { price(line) } }
  end

  private

  def price(line)
    ask!(nil, 'times') if line.item.daily? && line.item.times.nil?
    amount, rule = choose(line)
    return @ledger.company('no_price', product: line.item.name) unless amount.positive?

    line.charge(amount, rule: rule)
    @ledger.note(rule, 'applied') if rule
    CommercialRules::Packages.new(@rules, @situation, @ledger).perform(line, @lines)
  end

  # [price, rule]
  def choose(line)
    fitting = @rules.select { |rule| rule.kind == 'price' && rule.covers?(line.product) && fits?(rule, line) }
    prices = fitting.index_with { |rule| amount_of(rule, line) }.compact
    return [line.item.list_price, nil] if prices.empty?

    best = closest(prices.keys, line)
    conflict!('price', best) if prices.values_at(*best).uniq.many?
    [prices[best.first], best.first]
  end

  def closest(rules, line)
    top = rules.map { |rule| rank(rule, line) }.max
    best, others = rules.partition { |rule| rank(rule, line) == top }
    others.each { |rule| @ledger.note(rule, 'not_applied', 'more_specific') }
    best
  end

  # nil when the quantity is in none of its ranges.
  def amount_of(rule, line)
    return rule.terms['amount'].to_d if rule.terms['tiers'].blank?

    number = measures(rule, line)[rule.terms['tier_by']] || ask!(rule, rule.terms['tier_by'])
    tier = rule.terms['tiers'].find { |row| in_range?(number, row) }
    return tier['amount'].to_d if tier

    @ledger.note(rule, 'not_applied', 'tiers')
    nil
  end

  def in_range?(number, row)
    number >= row['from'].to_d && (row['to'].blank? || number <= row['to'].to_d)
  end

  def rank(rule, line)
    [rule.closeness(line.product), rule.conditions.size + rule.terms.values_at('valid_from', 'valid_until').compact_blank.size]
  end
end
