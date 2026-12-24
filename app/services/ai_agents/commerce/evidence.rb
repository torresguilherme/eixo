# What a person can check of a calculation: the items, the quantities, the company's own value
# and where it was read, the total, or why there is none. Never the text of the model.
class AiAgents::Commerce::Evidence
  # What the customer still had to say, as the screens and the ready questions name it.
  MISSING = { 'idade' => 'age', 'periodo' => 'period', 'dia da semana' => 'weekday', 'cidade' => 'city', 'forma de pagamento' => 'payment',
              'tipo de cliente' => 'audience', 'produto' => 'product', 'medida' => 'size' }.freeze

  def self.of(result)
    { calculations: Array(result.settlement&.quotes&.values).map { |quote| new(quote).as_json }, lookups: Array(result.lookups) }.compact_blank
  end

  # Words of the customer that the model repeated: no address, document or phone is kept.
  def self.text(words)
    AiAgents::Redactor.call(words).gsub(AiAgents::Memory::ForgetRequest::EMAIL, '[…]').gsub(/\d[\d .()-]{6,}\d/, '[…]')
  end

  def initialize(quote)
    @quote = quote
  end

  def as_json
    return calculated if @quote.ok?

    { status: status, missing: @quote.problems.map(&:reason).filter_map { |reason| MISSING[reason] }.uniq, lines: lines }
  end

  private

  # pending: what the total still depends on, as the company wrote it.
  def calculated
    { status: 'calculated', total: decimal(@quote.total), lines: lines, complete: @quote.complete?,
      recovered: @quote.recovered.present?, corrected: @quote.instead_of.present?,
      pending: Array(@quote.pending).map { |value| self.class.text(value.line.truncate(240)) }.uniq }
  end

  def status
    @quote.problems.all? { |problem| problem.kind == :unsure } ? 'missing' : 'refused'
  end

  def lines
    @quote.lines.map do |line|
      { item: self.class.text(line.item), adjust: line.adjust.map { |value| adjustment(value) }, added: line.added.present?,
        **amounts(line), **origin(line.price.source) }
    end
  end

  def amounts(line)
    { quantity: line.quantity, times: line.times, price: line.price.amount, minimum: line.floor&.amount, total: line.total }
      .compact.transform_values { |number| decimal(number) }
  end

  def adjustment(value)
    { kind: value.kind.to_s, percent: decimal(value.amount * 100) }
  end

  def origin(source)
    source ? { code: source.id, source: AiAgents::Redactor.call(source.title) } : {}
  end

  def decimal(number)
    number.to_d.to_s('F')
  end
end
