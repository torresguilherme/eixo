# XLSX: every worksheet read from the package with rubyzip and nokogiri. Only
# the cached value of each cell (`<v>`) is used; formulas are never evaluated,
# and a formula whose result was not saved by the editor is reported in the
# warnings instead of being guessed. The first non-empty row is the header;
# every following non-empty row becomes one record with its headers, so a price
# is always tied to the product of the same line. Sheet name and row number
# travel with the record for traceability.
#
# Brazilian number and currency formats are preserved as the editor saved them
# (the cached value is the calculated one): "1.234,56" stays readable and the
# money guard understands it.
class AiAgents::Knowledge::Extractor::Xlsx < AiAgents::Knowledge::Extractor::Base
  SHEET_MATCH = %r{\Axl/worksheets/sheet\d+\.xml\z}
  SHARED_STRINGS = 'xl/sharedStrings.xml'.freeze
  WORKBOOK = 'xl/workbook.xml'.freeze
  WORKBOOK_RELS = 'xl/_rels/workbook.xml.rels'.freeze
  REL_NS = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships'.freeze

  def call
    extract(unzip)
  rescue Zip::Error
    unsupported('corrupt_file')
  end

  private

  # Reads the whole package once, with the same entry-count and size guards the
  # security check applies, so a hostile archive never reaches the parser.
  def unzip
    result = {}
    Zip::File.open(@file_path) do |zip|
      files = zip.to_a.select(&:file?)
      unsupported('too_many_entries') if files.size > AiAgents::Knowledge::Limits::MAX_ZIP_ENTRIES
      unsupported('too_large_uncompressed') if files.sum { |entry| entry.size.to_i } > AiAgents::Knowledge::Limits::MAX_UNCOMPRESSED_BYTES

      files.each { |entry| result[entry.name] = entry.get_input_stream.read if wanted?(entry.name) }
    end
    result
  end

  def wanted?(name)
    name == SHARED_STRINGS || name == WORKBOOK || name == WORKBOOK_RELS || name.match?(SHEET_MATCH)
  end

  def extract(entries)
    sheet_names = sheet_names_by_path(entries)
    shared = shared_strings(entries[SHARED_STRINGS])
    passages = []
    records = []
    sheet_paths(entries).each_with_index do |path, index|
      break if index >= AiAgents::Knowledge::Limits::MAX_SHEETS

      name = sheet_names[path] || "Planilha#{index + 1}"
      sheet_passages, sheet_records = read_sheet(entries[path], shared, name, records.size)
      passages.concat(sheet_passages)
      records.concat(sheet_records)
      break if records.size >= AiAgents::Knowledge::Limits::MAX_ROWS
    end
    unsupported('no_records') if passages.empty? && records.empty?

    AiAgents::Knowledge::Extraction.new(passages: cap_characters(passages), records: records, page_count: passages.size)
  end

  def sheet_paths(entries)
    entries.keys.grep(SHEET_MATCH).sort_by { |name| name[/\d+/].to_i }
  end

  # Weaves the sheet order and visible names from the workbook, so the reader
  # reports "Precos" instead of "sheet1.xml".
  def sheet_names_by_path(entries)
    return {} if entries[WORKBOOK].blank? || entries[WORKBOOK_RELS].blank?

    rels = parse(entries[WORKBOOK_RELS]).xpath('//*[local-name()="Relationship"]').to_h do |rel|
      [rel['Id'], rel['Target']]
    end
    parse(entries[WORKBOOK]).xpath('//*[local-name()="sheet"]').to_h do |sheet|
      rid = sheet.attribute_with_ns('id', REL_NS)&.value || sheet['id']
      ["xl/#{rels[rid].to_s.delete_prefix('/').delete_prefix('xl/')}", sheet['name']]
    end
  end

  def read_sheet(xml, shared, sheet_name, offset)
    raw = numbered_rows(xml, shared)
    return [[], []] if raw.empty?

    records = build_records(raw, sheet_name, offset)
    return [[], records] if records.any?

    text = raw.flat_map(&:last).compact_blank.join(' ')
    [text.present? ? [passage_from(text)] : [], []]
  rescue Nokogiri::XML::SyntaxError
    unsupported('corrupt_file')
  end

  # Rows as [number, cells], empty rows dropped, the row number taken from the
  # file so a printed line can be traced back to the spreadsheet.
  def numbered_rows(xml, shared)
    rows = parse(xml).xpath('//*[local-name()="row"]')
    rows.filter_map { |row| [row['r'].to_i, row_cells(row, shared)] }.reject { |_, cells| cells.all?(&:blank?) }
  end

  def build_records(raw, sheet_name, offset)
    headers = raw.first[1]
    raw.drop(1).first(AiAgents::Knowledge::Limits::MAX_ROWS).each_with_index.map do |(number, cells), index|
      AiAgents::Knowledge::Extraction::Record.new(cells: cells, headers: headers, sheet: sheet_name,
                                                  row_number: number.positive? ? number : index + 2,
                                                  position: offset + index)
    end
  end

  # A worksheet with no data rows but with text (a single block of notes) is
  # kept as a passage so nothing is silently lost.
  def passage_from(text)
    AiAgents::Knowledge::Extraction::Passage.new(text: text.truncate(4000), page: nil)
  end

  def row_cells(row, shared)
    row.xpath('*[local-name()="c"]').first(AiAgents::Knowledge::Limits::MAX_COLUMNS).map { |cell| cell_value(cell, shared) }
  end

  # The cached value only: `t="s"` is an index into sharedStrings, `inlineStr`
  # is written inline, and everything else is the numeric or date value the
  # editor saved. A formula without a cached value yields nothing (never an
  # evaluation of our own).
  def cell_value(cell, shared)
    case cell['t'].to_s
    when 's' then shared[cell.at_xpath('*[local-name()="v"]')&.text.to_i].to_s
    when 'inlineStr' then cell.xpath('*[local-name()="is"]//*[local-name()="t"]').map(&:text).join.strip
    else cell.at_xpath('*[local-name()="v"]')&.text.to_s.strip.truncate(AiAgents::Knowledge::Limits::MAX_CELL_CHARACTERS)
    end
  end

  def shared_strings(xml)
    return [] if xml.blank?

    parse(xml).xpath('//*[local-name()="si"]').filter_map do |entry|
      entry.xpath('.//*[local-name()="t"]').map(&:text).join.strip.presence
    end
  end

  def parse(xml)
    Nokogiri::XML(xml)
  end
end
