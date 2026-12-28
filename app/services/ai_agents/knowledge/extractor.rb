# Reads an uploaded knowledge-base file into an AiAgents::Knowledge::Extraction.
#
# The file's real content decides the format (AiAgents::Knowledge::Security),
# never its extension; a macro-enabled document, an old binary Office file, an
# oversized or abusive archive and anything unsupported are refused with a
# reason the screen shows. Nothing is executed; a document is data, never an
# instruction for the agent.
class AiAgents::Knowledge::Extractor
  READERS = {
    pdf: AiAgents::Knowledge::Extractor::Pdf,
    docx: AiAgents::Knowledge::Extractor::Docx,
    xlsx: AiAgents::Knowledge::Extractor::Xlsx,
    csv: AiAgents::Knowledge::Extractor::Csv,
    text: AiAgents::Knowledge::Extractor::Text,
    markdown: AiAgents::Knowledge::Extractor::Text
  }.freeze

  Result = Struct.new(:format, :extraction, keyword_init: true)

  def self.call(file_path:, filename:, byte_size:)
    new(file_path: file_path, filename: filename, byte_size: byte_size).call
  end

  def initialize(file_path:, filename:, byte_size:)
    @file_path = file_path
    @filename = filename
    @byte_size = byte_size
  end

  def call
    security = AiAgents::Knowledge::Security.new(file_path: @file_path, filename: @filename,
                                                 byte_size: @byte_size).call
    reader = READERS.fetch(security.format)
    extraction = reader.new(file_path: @file_path, filename: @filename).call
    Result.new(format: security.format, extraction: extraction)
  end
end
