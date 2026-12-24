# Packages that fit the quantity, the largest first ("5 sessões por R$ 400": 7 sessions are one
# package and 2 more at the usual price).
class CommercialRules::Packages
  include CommercialRules::PriceCheck

  def initialize(rules, situation, ledger)
    @packages = rules.select { |rule| rule.kind == 'package' }
    @situation = situation
    @ledger = ledger
  end

  def perform(line, lines)
    @lines = lines
    packs = @packages.select { |rule| rule.covers?(line.product) && fits?(rule, line) }
    return if packs.empty?

    agree!(packs)
    charge(line, packs)
  end

  private

  # Two prices for the same package, or packages counted in different ways.
  def agree!(packs)
    conflict!('package', packs) if packs.map { |rule| rule.terms['by'] }.uniq.many?

    same_size = packs.group_by { |rule| rule.terms['size'].to_d }.values
    clash = same_size.find { |rules| rules.map { |rule| rule.terms['amount'].to_d }.uniq.many? }
    conflict!('package', clash) if clash
  end

  def charge(line, packs)
    by_times = packs.first.terms['by'] == 'times'
    counts, rest = fill(packs, by_times ? line.times.to_d : line.quantity)
    return unsold(line, packs) if rest.positive? && packs.any? { |rule| rule.terms['extra'] == 'none' }

    amount = cost(counts) + (rest * line.unit_price)
    line.charge(line.unit_price, rule: counts.keys.first, amount: amount * (by_times ? line.quantity : line.times)) if counts.any?
  end

  def cost(counts)
    counts.sum { |rule, count| count * rule.terms['amount'].to_d }
  end

  # { rule => how many }, and what is left out of the packages.
  def fill(packs, number)
    counts = {}
    packs.sort_by { |rule| -rule.terms['size'].to_d }.each do |rule|
      count = (number / rule.terms['size'].to_d).floor
      @ledger.note(rule, 'not_applied', 'size') if count.zero?
      next if count.zero?

      @ledger.note(rule, 'applied')
      counts[rule] = count
      number -= count * rule.terms['size'].to_d
    end
    [counts, number]
  end

  def unsold(line, packs)
    line.unprice
    sizes = packs.map { |rule| rule.terms['size'] }.sort_by(&:to_d)
    @ledger.refusal ||= { code: 'only_packages', product: line.item.name, value: sizes.join(', '), name: packs.first.name }
  end
end
