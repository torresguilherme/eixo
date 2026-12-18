# What the extractors return: the pieces the knowledge base stores as chunks.
#
# - passages: free text (documents, typed text), each with its page when known.
# - records:  spreadsheet rows, each a whole line with its headers, so a price
#   is always tied to the product of that same line.
# - warnings: what could not be read (a scanned page, a formula without a
#   cached value), shown to the administrator instead of being hidden.
# - page_count / record_count: what the source screen shows.
class AiAgents::Knowledge::Extraction
  Passage = Struct.new(:text, :page, keyword_init: true)
  Record = Struct.new(:cells, :headers, :sheet, :row_number, :position, keyword_init: true)

  attr_reader :passages, :records, :warnings, :page_count, :record_count

  def initialize(passages: [], records: [], warnings: [], page_count: nil)
    @passages = passages
    @records = records
    @warnings = warnings
    @page_count = page_count
    @record_count = records.size
  end
end
