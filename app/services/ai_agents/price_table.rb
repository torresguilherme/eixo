# The amounts the company wrote in the rows of a spreadsheet, each with the case its row and
# column are for: "Produto: Camiseta | 10 a 29 peças: R$ 34 | 30 a 99 peças: R$ 29" has two
# prices for one product, and only one of them is right for 40 pieces.
#
# A cell fits when the reply talks about its row and, among the amounts of that row, no
# other column is closer to the case (the quantity, the day, the kind of fee).
class AiAgents::PriceTable
  Cell = Struct.new(:amount, :header, :row, keyword_init: true)
  Row = Struct.new(:subject, :text, :cells, keyword_init: true)

  CELL = /([^:|]+):\s*([^|]*)/
  LINE_NUMBER = /\Alinha \d+,\s*/i
  RANGE = /\b(\d+) (?:a|ate) (\d+)\b/
  FROM = /\b(?:a partir de|acima de|mais de|minimo(?: de)?) (\d+)\b|\b(\d+) [a-z]* ?ou mais\b/
  UP_TO = /\b(?:ate|no maximo) (\d+)\b/

  # "10 a 29 peças", "a partir de 11 anos", "até 4 anos".
  def self.range(text)
    if (found = text.match(RANGE)) then found[1].to_i..found[2].to_i
    elsif (found = text.match(FROM)) then (found[1] || found[2]).to_i..
    elsif (found = text.match(UP_TO)) then 0..found[1].to_i
    end
  end

  def initialize(sources)
    @sources = sources.select { |source| source.kind == 'document' }
  end

  def rows
    @rows ||= @sources.flat_map { |source| source.text.to_s.lines }.select { |line| line.include?(' | ') }.filter_map { |line| row(line) }
  end

  # sentence: where the amount is, or its parts from the nearest to the widest; talk: the reply and what the customer asked.
  def fits?(amount, sentence:, talk:, quantities:)
    cells_of(amount, talk).any? { |cell| best?(cell, sentence, talk, quantities) }
  end

  # The amounts that fit this case in the rows named.
  def fitting(sentence:, talk:, quantities:)
    said = AiAgents::TextMatch.stems(talk)
    named = rows.select { |row| (row.subject & said).size >= [row.subject.size, 2].min }
    named.flat_map(&:cells).select { |cell| best?(cell, sentence, talk, quantities) }.map(&:amount)
  end

  # The amount is in the row being talked about, in a column for another case: its text.
  def misplaced(amount, sentence:, talk:, quantities:)
    cells = cells_of(amount, talk).select { |cell| range(cell.header) }
    right = cells.flat_map { |cell| cell.row.cells }.select { |cell| in_range?(cell, sentence, quantities) }
    cells.first.row.text if right.any? && !cells.intersect?(right)
  end

  private

  def row(line)
    text = line.strip.sub(LINE_NUMBER, '')
    (_, name), *others = text.scan(CELL)
    row = Row.new(subject: AiAgents::TextMatch.stems(name), text: text)
    row.cells = others.filter_map { |header, value| cell(row, header, value) }
    row if row.subject.any? && row.cells.any?
  end

  def cell(row, header, value)
    amount = AiAgents::Guard::Money.scan(value).first&.fetch(:amount)
    Cell.new(amount: amount, header: AiAgents::TextMatch.normalize(header), row: row) if amount
  end

  # The rows talked about: those with most of their name in the conversation.
  def cells_of(amount, talk)
    said = AiAgents::TextMatch.stems(talk)
    shares = rows.index_with { |row| (row.subject & said).size.to_f / row.subject.size }
    near = shares.select { |_, share| share.positive? && share >= [shares.values.max, 0.5].min }.keys
    near.flat_map(&:cells).select { |cell| AiAgents::Guard::Money.same?(cell.amount, amount) }
  end

  def best?(cell, sentence, talk, quantities)
    others = cell.row.cells.reject { |other| AiAgents::Guard::Money.same?(other.amount, cell.amount) }
    return true if others.empty?

    score = score(cell, sentence, talk, quantities)
    score.positive? && others.all? { |other| score >= score(other, sentence, talk, quantities) }
  end

  def score(cell, sentence, talk, quantities)
    return in_range?(cell, sentence, quantities) ? 1.0 : 0.0 if range(cell.header)

    stems = AiAgents::TextMatch.stems(cell.header)
    return 0.0 if stems.empty?

    here = (stems & stems_of(near(cell.row, sentence))).size.to_f / stems.size
    here.positive? ? 1 + here : (stems & stems_of(talk)).size.to_f / stems.size / 2
  end

  def stems_of(text)
    AiAgents::TextMatch.stems(AiAgents::Weekdays.in_portuguese(text))
  end

  # The nearest part that names a column of the row.
  def near(row, sentence)
    headers = row.cells.flat_map { |cell| AiAgents::TextMatch.stems(cell.header) }
    parts = Array(sentence)
    parts.find { |part| stems_of(part).intersect?(headers) } || parts.last
  end

  # The customer's quantity is in it, or the reply says which one it is.
  def in_range?(cell, sentence, quantities)
    range = range(cell.header)
    return false if range.nil?

    stated = [range.begin, range.end].compact.reject(&:zero?)
    numbers = AiAgents::TextMatch.normalize(Array(sentence).last).scan(/\d+/).map(&:to_i)
    quantities.any? { |quantity| range.cover?(quantity) } || (stated - numbers).empty?
  end

  def range(header)
    self.class.range(header)
  end
end
