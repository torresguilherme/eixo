# Conditions that disagree before any customer asks: found when publishing, so the company decides
# with both in front of it. The engine still refuses to choose when it meets one it did not see here.
class CommercialRules::Clashes
  def initialize(account)
    @account = account
  end

  # Errors of publishing these revisions with what stays in force.
  def between(revisions)
    ids = revisions.map(&:commercial_rule_id)
    staying = @account.commercial_rule_revisions.published.where.not(commercial_rule_id: ids).to_a
    pairs = revisions.product(staying) + revisions.combination(2).to_a
    pairs.filter_map { |one, other| { field: 'base', code: clash(one, other), names: [one.name, other.name] } if clash(one, other) }
  end

  # Of everything in force, for the warnings of the list: { rule id => [names] }
  def in_force(rules)
    rules.combination(2).each_with_object(Hash.new { |hash, key| hash[key] = [] }) do |(one, other), found|
      next unless clash(one, other)

      found[one.commercial_rule_id] << other.name
      found[other.commercial_rule_id] << one.name
    end
  end

  private

  def clash(one, other)
    return unless comparable?(one, other)
    return 'duplicate' if content(one) == content(other)

    'conflict' if one.terms['conditions'] == other.terms['conditions'] && single?(one, other)
  end

  def comparable?(one, other)
    one.kind == other.kind && one.terms['scope'] == other.terms['scope'] && !apart?(one.terms, other.terms) &&
      (one.kind != 'fee' || single?(one, other))
  end

  # In force at different times: this year's price and next year's.
  def apart?(one, other)
    [[one, other], [other, one]].any? do |first, second|
      first['valid_until'].present? && second['valid_from'].present? && first['valid_until'] < second['valid_from']
    end
  end

  def content(revision)
    revision.terms.except('valid_from', 'valid_until', 'combine')
  end

  # Fees with different names add up; discounts say how they combine. The others are only one.
  def single?(one, other)
    case one.kind
    when 'price', 'installments', 'minimum' then one.terms['measure'] == other.terms['measure']
    when 'package' then one.terms['size'] == other.terms['size']
    when 'freight' then shared_place?(one, other)
    when 'fee' then AiAgents::TextMatch.same?(one.name, other.name)
    end
  end

  def shared_place?(one, other)
    places = [one, other].map do |revision|
      revision.terms['rows'].flat_map { |row| row['places'].map { |place| CommercialRules::ConditionCheck.place(place) } }
    end
    places.first.intersect?(places.last)
  end
end
