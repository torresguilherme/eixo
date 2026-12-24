# The part Pricing and Packages share: a price that depends on something nobody said stops there
# (throw :unpriced), with the question or the pending noted, instead of going on with a guess.
module CommercialRules::PriceCheck
  private

  def fits?(rule, line)
    answer = CommercialRules::ConditionCheck.new(rule, @situation, item: line.item, measures: measures(rule, line)).answer
    ask!(rule, answer.field) if answer.unknown?
    crosses!(rule) if answer.mixed?
    @ledger.note(rule, 'not_applied', answer.field) if answer.no?
    answer.yes?
  end

  def measures(rule, line)
    CommercialRules::Measure.new(rule, @lines, line)
  end

  def ask!(rule, field)
    @ledger.ask(rule, field, blocks: 'price')
    throw :unpriced
  end

  def crosses!(rule)
    @ledger.note(rule, 'unknown', 'crosses_period')
    @ledger.company('crosses_period', name: rule.name)
    throw :unpriced
  end

  def conflict!(code, rules)
    @ledger.conflict(code, rules)
    throw :unpriced
  end
end
