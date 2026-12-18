# DOCX: paragraphs and tables of `word/document.xml`, read from the package
# with rubyzip and parsed with nokogiri. A table becomes rows, each row one
# record with the first row as headers when it looks like a header, so a table
# of products and prices keeps its columns. The rest of the package (styles,
# images, embedded objects, external links) is ignored; nothing is executed.
class AiAgents::Knowledge::Extractor::Docx < AiAgents::Knowledge::Extractor::Base
  DOCUMENT_ENTRY = 'word/document.xml'.freeze
  W = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'.freeze
  PARAGRAPH_CHAR_LIMIT = 4000
  TABLE_MAX_COLUMNS = AiAgents::Knowledge::Limits::MAX_COLUMNS

  def call
    body = parse_body(read_document)
    passages, records = walk(body.xpath('./w:p | ./w:tbl', 'w' => W))
    unsupported('no_text') if passages.empty? && records.empty?

    AiAgents::Knowledge::Extraction.new(passages: cap_characters(passages), records: records, page_count: passages.size)
  end

  private

  def read_document
    Zip::File.open(@file_path) do |zip|
      entry = zip.find_entry(DOCUMENT_ENTRY)
      unsupported('corrupt_file') if entry.nil?

      entry.get_input_stream.read
    end
  rescue Zip::Error
    unsupported('corrupt_file')
  end

  def parse_body(xml)
    Nokogiri::XML(xml).at_xpath('/w:document/w:body', 'w' => W) || unsupported('corrupt_file')
  end

  def walk(blocks)
    passages = []
    records = []
    blocks.each do |block|
      if block.name == 'p'
        add_paragraph(passages, block)
      else
        records.concat(rows_from_table(block, records.size))
      end
      break if passages.size + records.size >= AiAgents::Knowledge::Limits::MAX_ROWS
    end
    [passages, records]
  end

  def add_paragraph(passages, block)
    text = block.xpath('.//w:t', 'w' => W).map(&:text).join.strip
    return if text.blank?

    passages << AiAgents::Knowledge::Extraction::Passage.new(text: text.truncate(PARAGRAPH_CHAR_LIMIT), page: nil)
  end

  def rows_from_table(table, offset)
    raw_rows = table.xpath('./w:tr', 'w' => W).filter_map { |row| table_row(row) }
    return [] if raw_rows.empty?

    headers = raw_rows.first
    raw_rows.drop(1).first(AiAgents::Knowledge::Limits::MAX_ROWS).each_with_index.map do |cells, index|
      AiAgents::Knowledge::Extraction::Record.new(cells: cells, headers: headers, sheet: nil, row_number: index + 2,
                                                  position: offset + index)
    end
  end

  def table_row(row)
    cells = row.xpath('./w:tc', 'w' => W).first(TABLE_MAX_COLUMNS).map { |cell| cell_text(cell) }
    cells if cells.any?(&:present?)
  end

  def cell_text(cell)
    cell.xpath('.//w:t', 'w' => W).map(&:text).join.strip.truncate(AiAgents::Knowledge::Limits::MAX_CELL_CHARACTERS)
  end
end
