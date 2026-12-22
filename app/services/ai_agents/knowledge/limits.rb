# The deterministic limits of the knowledge base. They guard the worker and the
# database against oversized or hostile files: a document is data, never code,
# and nothing in it is ever executed.
module AiAgents::Knowledge::Limits
  UNITS = {
    kilobytes: 1024,
    megabytes: 1024 * 1024
  }.freeze

  # Per file, on the bytes the customer uploaded.
  MAX_FILE_BYTES = 10 * UNITS[:megabytes]
  # Total uncompressed bytes a zip may expand to (zip-bomb guard).
  MAX_UNCOMPRESSED_BYTES = 50 * UNITS[:megabytes]
  # Entries a single OOXML package may contain.
  MAX_ZIP_ENTRIES = 2000
  # PDF pages read.
  MAX_PAGES = 300
  # Rows read per worksheet (and per CSV), counting only non-empty ones.
  MAX_ROWS = 9000
  # Worksheets read per workbook.
  MAX_SHEETS = 20
  # Columns read per row.
  MAX_COLUMNS = 60
  # Characters extracted from one file. Beyond this the rest is dropped and the
  # source is marked with a warning.
  MAX_CHARACTERS = 200 * 1000
  # Sources one company may keep.
  MAX_SOURCES_PER_ACCOUNT = 200
  # Characters of a single cell before it is truncated.
  MAX_CELL_CHARACTERS = 2000
end
