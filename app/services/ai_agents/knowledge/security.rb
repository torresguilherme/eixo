# Decides what a file really is, from its bytes and never from its extension,
# and refuses what the knowledge base must not read:
#
# - a macro-enabled document (docm, xlsm, dotm, xltm): refused, so no macro is
#   ever stored next to the knowledge;
# - an old binary Office file (doc, xls): refused with a note to convert;
# - an archive that expands beyond Limits::MAX_UNCOMPRESSED_BYTES or holds too
#   many entries (zip bomb);
# - a file larger than Limits::MAX_FILE_BYTES;
# - anything that is not one of the supported formats.
#
# The check reads the first bytes for Marcel and, for OOXML, opens the package
# with rubyzip to look at its real content types and entry sizes. Nothing is
# executed and no external resource is fetched.
class AiAgents::Knowledge::Security
  # Real content types the knowledge base accepts, by extension the customer
  # used (only to pick the reader, never to trust the file).
  ACCEPTED = {
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document' => :docx,
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' => :xlsx,
    'text/csv' => :csv,
    'text/plain' => :text,
    'text/markdown' => :markdown
  }.freeze
  # Macro-enabled packages: their internals are the same OOXML, but the format
  # itself invites running code, so they are refused outright.
  MACRO_TYPES = %w[
    application/vnd.ms-word.document.macroEnabled.12
    application/vnd.ms-word.template.macroEnabled.12
    application/vnd.ms-excel.sheet.macroEnabled.12
    application/vnd.ms-excel.template.macroEnabled.12
    application/vnd.ms-excel.sheet.binary.macroEnabled.12
  ].freeze
  LEGACY_OFFICE = {
    'application/msword' => 'doc',
    'application/vnd.ms-excel' => 'xls',
    'application/vnd.ms-powerpoint' => 'ppt'
  }.freeze
  OOXML_TYPES = %i[docx xlsx].freeze

  Result = Struct.new(:format, :content_type, :declared_extension, keyword_init: true)

  def initialize(file_path:, filename:, byte_size:)
    @file_path = file_path
    @filename = filename.to_s
    @byte_size = byte_size.to_i
  end

  def call
    check_size!
    content_type = detect_content_type
    unsupported('pdf_disabled') if content_type == 'application/pdf'
    check_not_macro!(content_type)
    check_not_legacy!(content_type)
    format = ACCEPTED[content_type] || detect_by_extension(content_type)
    unsupported('unknown_type', detail: content_type) if format.nil?

    inspect_package! if OOXML_TYPES.include?(format)
    Result.new(format: format, content_type: content_type, declared_extension: extension)
  end

  private

  def check_size!
    return if @byte_size.between?(1, AiAgents::Knowledge::Limits::MAX_FILE_BYTES)

    unsupported('too_large')
  end

  def detect_content_type
    Marcel::MimeType.for(Pathname.new(@file_path), name: @filename)
  rescue StandardError
    'application/octet-stream'
  end

  def check_not_macro!(content_type)
    unsupported('macro') if MACRO_TYPES.include?(content_type)
  end

  def check_not_legacy!(content_type)
    legacy = LEGACY_OFFICE[content_type]
    unsupported('legacy_office', detail: legacy) if legacy
  end

  # Marcel sometimes sees a text-based format as text/plain; the extension
  # decides between CSV and Markdown in that case.
  def detect_by_extension(content_type)
    return nil unless content_type.start_with?('text/')

    case extension
    when 'csv', 'tsv' then :csv
    when 'md', 'markdown' then :markdown
    when 'txt' then :text
    end
  end

  # Opens the OOXML package and refuses abusive archives before the reader sees
  # them. `validate_entry_sizes` on Zip makes rubyzip confirm the declared size.
  def inspect_package!
    entries = Zip::File.open(@file_path).to_a.select(&:file?)
    unsupported('too_many_entries') if entries.size > AiAgents::Knowledge::Limits::MAX_ZIP_ENTRIES

    total = entries.sum { |entry| entry.size.to_i }
    unsupported('too_large_uncompressed') if total > AiAgents::Knowledge::Limits::MAX_UNCOMPRESSED_BYTES
  rescue Zip::Error
    unsupported('corrupt_archive')
  end

  def extension
    File.extname(@filename).delete_prefix('.').downcase
  end

  def unsupported(code, detail: nil)
    message = [code, detail].compact.join(AiAgents::Knowledge::UnsupportedFileError::SEPARATOR)
    raise AiAgents::Knowledge::UnsupportedFileError, message
  end
end
