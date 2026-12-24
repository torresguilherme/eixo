# How many (or how much) a condition is compared with. Products named in the same condition count
# together when the company says so ("10 marmitas, misturando os sabores").
class CommercialRules::Measure
  def initialize(rule, lines, line = nil)
    @rule = rule
    @lines = lines
    @line = line
  end

  def [](field)
    case field
    when 'quantity' then counted.sum(&:quantity)
    when 'times' then counted.filter_map { |line| line.item.times }.max
    else products
    end
  end

  private

  # Not known until every product has its price.
  def products
    @lines.sum(&:net) if @lines.all?(&:priced?)
  end

  def alone?
    @line && !@rule.terms['together']
  end

  def counted
    alone? ? [@line] : @lines.select { |line| @rule.covers?(line.product) }
  end
end
