module CsvHelper
  def csv_line(values)
    CSVSafe.generate_line(values, col_sep: SpreadsheetFormat.separator).html_safe # rubocop:disable Rails/OutputSafety
  end
end
