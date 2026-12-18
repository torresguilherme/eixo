# CSV and TSV: the separator is detected from the first non-empty line (comma,
# semicolon or tab — Brazilian exports use the semicolon). The first non-empty
# line is the header; every following non-empty line becomes one record with
# its headers, exactly like a spreadsheet row, so a price stays tied to its
# product.
class AiAgents::Knowledge::Extractor::Csv < AiAgents::Knowledge::Extractor::Base
  SEPARATORS = [',', ';', "\t"].freeze

  def call
    text = read_text
    unsupported('no_text') if text.blank?

    records = rows_to_records(parse(text))
    AiAgents::Knowledge::Extraction.new(records: records, warnings: records.empty? ? ['no_records'] : [])
  end

  private

  def rows_to_records(rows)
    headers = nil
    records = []
    rows.each do |row|
      cells = normalize_row(row)
      next if cells.all?(&:blank?)
      break if records.size >= AiAgents::Knowledge::Limits::MAX_ROWS

      if headers.nil?
        headers = cells
      else
        records << record(cells, headers, records.size)
      end
    end
    records
  end

  def normalize_row(row)
    row.map { |cell| cell.to_s.strip.truncate(AiAgents::Knowledge::Limits::MAX_CELL_CHARACTERS) }
  end

  def record(cells, headers, index)
    AiAgents::Knowledge::Extraction::Record.new(cells: cells, headers: headers, sheet: nil, row_number: index + 2,
                                                position: index)
  end

  def parse(text)
    CSV.parse(text, col_sep: detect_separator(text), row_sep: :auto, liberal_parsing: true)
  rescue CSV::MalformedCSVError
    unsupported('corrupt_file')
  end

  def detect_separator(text)
    line = text.each_line.find { |candidate| candidate.strip.present? }.to_s
    SEPARATORS.max_by { |separator| line.count(separator) }
  end
end
