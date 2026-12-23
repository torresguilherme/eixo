require 'csv'

class DataImports::Csv::Reader
  CHUNK_SIZE = 64.kilobytes
  attr_reader :headers

  # reserved: column names the account already uses, never translated.
  def initialize(attachment, reserved: [])
    @attachment = attachment
    @reserved = reserved
  end

  def each
    return enum_for(:each) unless block_given?

    @attachment.open do |source|
      Tempfile.create(['contacts-utf8', '.csv']) do |file|
        transcode(source, file)
        csv = CSV.new(file, headers: true, skip_blanks: true, col_sep: separator(file),
                            max_field_size: DataImports::Csv::UploadValidator::MAX_FIELD_SIZE)
        row = csv.shift
        read_headers(csv.headers)
        refuse!('no_rows') unless row

        number = 0
        while row
          number += 1
          validate_row!(row, number)
          yield fields_of(row, number), number
          row = csv.shift
        end
      end
    end
  end

  private

  def transcode(source, target)
    converter = Encoding::Converter.new(DataImports::Csv::Dialect.encoding(source).name, 'UTF-16LE', invalid: :replace, undef: :replace, replace: '')
    first = true
    while (chunk = source.read(CHUNK_SIZE))
      output = converter.convert(chunk).encode('UTF-8')
      output = output.delete_prefix("\uFEFF") if first
      first = false
      target.write(output)
    end
    target.write(converter.finish.encode('UTF-8'))
    target.rewind
  end

  def separator(file)
    DataImports::Csv::Dialect.separator(file.gets).tap { file.rewind }
  end

  def fields_of(row, number)
    fields = DataImports::Csv::RejectedRowsFormat.decode_row(row.to_h, row_number: number)
    fields.transform_keys { |name| @translations.fetch(name, name) }
  end

  def read_headers(headers)
    @headers = headers
    validate_headers!
    original = DataImports::Csv::RejectedRowsFormat.decode_headers(@headers)
    @headers = DataImports::Csv::ColumnNames.translate(original, reserved: @reserved)
    @translations = original.zip(@headers).to_h
    validate_headers!
    require_identity!
  end

  def validate_headers!
    return if @headers.is_a?(Array) && @headers.all?(&:present?) && @headers.uniq == @headers

    refuse!('columns')
  end

  def require_identity!
    return if @headers.intersect?(%w[name email identifier phone_number])

    refuse!('identity_column')
  end

  def validate_row!(row, number)
    limits = DataImports::Csv::UploadValidator
    refuse!('too_many_rows') if number > limits::MAX_ROWS
    refuse!('too_many_values', row_number: number) if row.headers.include?(nil)
    refuse!('field_too_large', row_number: number) if row.fields.any? { |value| value.to_s.bytesize > limits::MAX_FIELD_SIZE }
  end

  def refuse!(reason, **)
    raise CustomExceptions::DataImport::InvalidCsvError, I18n.t("errors.data_import.csv.#{reason}", **)
  end
end
