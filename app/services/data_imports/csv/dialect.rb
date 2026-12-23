# How the file was saved. Excel in Brazil writes Windows-1252 text separated by semicolons;
# reading it as UTF-8 with commas would drop every accent and see a single column.
class DataImports::Csv::Dialect
  BOM = "\xEF\xBB\xBF".b.freeze
  SEPARATORS = [',', ';', "\t"].freeze

  # The source encoding: UTF-8 when marked or valid from start to end.
  def self.encoding(source)
    source.rewind
    return Encoding::UTF_8 if source.read(BOM.bytesize)&.b == BOM

    source.rewind
    valid_utf8?(source) ? Encoding::UTF_8 : Encoding::Windows_1252
  ensure
    source.rewind
  end

  # The separator found most often in the column names, outside quotes. A comma when in doubt.
  def self.separator(header_line)
    names = header_line.to_s.gsub(/"[^"]*"/, '')
    SEPARATORS.max_by.with_index { |separator, index| [names.count(separator), -index] }
  end

  # A character may be cut between two chunks, so the tail is carried to the next one.
  def self.valid_utf8?(source)
    rest = ''.b
    while (chunk = source.read(DataImports::Csv::Reader::CHUNK_SIZE))
      text = (rest + chunk).force_encoding(Encoding::UTF_8)
      clean = text.scrub('')
      return false if text.bytesize - clean.bytesize > 3
      return false unless text.byteslice(0, clean.bytesize) == clean

      rest = text.byteslice(clean.bytesize..).b
    end
    rest.empty?
  end
  private_class_method :valid_utf8?
end
