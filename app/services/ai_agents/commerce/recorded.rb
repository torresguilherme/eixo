# The totals already worked out for a suggestion, for the edit a person makes to it: the same
# customer and the same case, so they still hold while the company's values are the same.
class AiAgents::Commerce::Recorded
  # calculations: AiAgents::Commerce::Evidence#as_json, as stored in the run.
  def initialize(calculations, sources)
    @values = AiAgents::Commerce::Values.new(sources)
    @calculations = Array(calculations).select { |entry| entry['status'] == 'calculated' && entry['lines'].all? { |line| current?(line) } }
  end

  def computed
    @calculations.flat_map { |entry| [entry['total'], *entry['lines'].pluck('total')] }.map(&:to_d).uniq
  end

  def proven
    computed + lines.map { |line| line['price'].to_d }
  end

  def settled
    lines.flat_map { |line| [[:money, line['price'].to_d], *line['adjust'].map { |adjust| [:percent, adjust['percent'].to_d] }] }.uniq
  end

  def counts
    lines.flat_map { |line| [line['quantity'], line['times']] }.compact.map(&:to_d).uniq
  end

  def items
    lines.pluck('item')
  end

  # The person writes no codes, only the amounts themselves.
  def source_of(_code)
    nil
  end

  def owed?
    false
  end

  def discounted?
    lines.any? { |line| line['adjust'].any? { |adjust| adjust['kind'] == 'off' } }
  end

  def codes(_reply)
    []
  end

  private

  def lines
    @calculations.flat_map { |entry| entry['lines'] }
  end

  # A line taken from another total ("30% de sinal") has no source of its own.
  def current?(line)
    facts = line['adjust'].map { |adjust| [:percent, adjust['percent'].to_d] }
    facts << [:money, line['price'].to_d] if line['source']
    facts << [:money, line['minimum'].to_d] if line['minimum']
    facts.all? { |fact| @values.all.any? { |value| value.fact == fact } }
  end
end
