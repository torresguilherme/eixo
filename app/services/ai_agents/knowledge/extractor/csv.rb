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

    records = rows_to_records(text)
    AiAgents::Knowledge::Extraction.new(records: records, warnings: records.empty? ? ['no_records'] : [])
  rescue CSV::MalformedCSVError
    unsupported('corrupt_file')
  end

  private

  def rows_to_records(text)
    headers = nil
    records = []
    csv = CSV.new(StringIO.new(text), col_sep: detect_separator(text), row_sep: :auto, liberal_parsing: true)
    while (row = csv.shift)
      line_number = csv.lineno
      cells = normalize_row(row)
      next if cells.all?(&:blank?)
      break if records.size >= AiAgents::Knowledge::Limits::MAX_ROWS

      if headers.nil?
        headers = cells
      else
        records << record(cells, headers, line_number)
      end
    end
    records
  end

  def normalize_row(row)
    row.map { |cell| cell.to_s.strip.truncate(AiAgents::Knowledge::Limits::MAX_CELL_CHARACTERS) }
  end

  # The line number is the physical line in the file, so a printout line is
  # traceable even when empty lines were skipped.
  def record(cells, headers, line_number)
    AiAgents::Knowledge::Extraction::Record.new(cells: cells, headers: headers, sheet: nil,
                                                row_number: line_number, position: line_number)
  end

  def detect_separator(text)
    line = text.each_line.find { |candidate| candidate.strip.present? }.to_s
    SEPARATORS.max_by { |separator| line.count(separator) }
  end
end
