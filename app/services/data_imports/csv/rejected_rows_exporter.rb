class DataImports::Csv::RejectedRowsExporter
  def initialize(data_import)
    @data_import = data_import
  end

  def perform
    return if @data_import.items.failed.none?

    Tempfile.create(['rejected-contacts', '.csv']) do |file|
      file.write("\uFEFF") # so that Excel reads the accents
      write_rows(file)
      upload_file(file)
    end
  end

  private

  def write_rows(file)
    separator = SpreadsheetFormat.separator(@data_import.account.locale)
    headers = @data_import.source_metadata.fetch('headers').excluding('errors')
    file.write(DataImports::Csv::RejectedRowsFormat.generate_headers(headers + ['errors'], separator: separator))
    @data_import.items.failed.find_each do |item|
      values = headers.map { |header| item.metadata.fetch('fields')[header] } + [item.last_error_message]
      file.write(DataImports::Csv::RejectedRowsFormat.generate_line(values, separator: separator))
    end
  end

  def upload_file(file)
    file.rewind
    ActiveStorage::Blob.create_and_upload!(io: file, filename: "contacts-#{@data_import.id}-rejected.csv", content_type: 'text/csv')
  end
end
