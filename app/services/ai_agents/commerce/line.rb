# One line of a calculation: a value of the company x quantity x times, with the company's own
# percentages and minimum charge, rounded to the cent like the lines of a proposal
# (ProposalItem). price, adjust and floor are AiAgents::Commerce::Values::Value.
AiAgents::Commerce::Line = Struct.new(:item, :price, :quantity, :times, :adjust, :floor, :added, keyword_init: true) do
  # One of a value by itself: a fee.
  def self.of(value, **extra)
    item = [value.subject, value.name, value.clause].compact.first.truncate(120)
    new(item: item, price: value, quantity: 1.to_d, times: 1.to_d, adjust: [], floor: nil, **extra)
  end

  def gross
    price.amount * quantity * times
  end

  def total
    adjusted = adjust.reduce(gross) { |sum, value| sum * value.factor }
    [adjusted, floor&.amount].compact.max.round(2, BigDecimal::ROUND_HALF_UP)
  end

  # What one of them costs after the percentages: "R$ 156,75 por mês".
  def unit_total
    (total / (quantity * times)).round(2, BigDecimal::ROUND_HALF_UP)
  end

  # What the line is about, by the first letters of its words.
  def stems
    AiAgents::TextMatch.stems(item)
  end

  def discounts
    adjust.select { |value| value.kind == :off }
  end
end
