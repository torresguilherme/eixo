class DataImports::Csv::UploadValidator
  MAX_FILE_SIZE = 50.megabytes
  MAX_ROWS = 250_000
  MAX_FIELD_SIZE = 1.megabyte

  def initialize(file)
    @file = file
  end

  def perform
    raise ArgumentError, I18n.t('errors.data_import.csv.choose_file') unless @file.is_a?(ActionDispatch::Http::UploadedFile)
    raise ArgumentError, I18n.t('errors.data_import.csv.extension') unless File.extname(@file.original_filename).casecmp?('.csv')
    raise ArgumentError, I18n.t('errors.data_import.csv.empty_file') unless @file.size.positive?
    raise ArgumentError, I18n.t('errors.data_import.csv.file_too_large') if @file.size > MAX_FILE_SIZE

    {}
  end
end
