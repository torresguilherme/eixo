require 'zip'
require 'prawn'

# Builds the files the knowledge-base specs feed the extractors, so no binary
# fixture is versioned and every case is visible in the spec itself.
module KnowledgeFixtures
  W = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'.freeze
  SS = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main'.freeze
  REL = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships'.freeze

  module_function

  def dir
    @dir ||= Dir.mktmpdir('knowledge-spec')
  end

  def path(name, content)
    file = File.join(dir, name)
    File.binwrite(file, content)
    file
  end

  # --- documents -----------------------------------------------------------

  def docx(paragraphs: [], tables: [])
    zip_with('word/document.xml' => docx_document(paragraphs, tables))
  end

  def docx_document(paragraphs, tables)
    body = +''
    paragraphs.each { |text| body << "<w:p><w:r><w:t>#{text}</w:t></w:r></w:p>" }
    tables.each { |rows| body << docx_table(rows) }
    %(<?xml version="1.0"?><w:document xmlns:w="#{W}"><w:body>#{body}</w:body></w:document>)
  end

  def docx_table(rows)
    rows_xml = rows.map do |row|
      cells = row.map { |cell| %(<w:tc><w:p><w:r><w:t>#{cell}</w:t></w:r></w:p></w:tc>) }.join
      "<w:tr>#{cells}</w:tr>"
    end.join
    "<w:tbl>#{rows_xml}</w:tbl>"
  end

  # --- spreadsheets --------------------------------------------------------

  # sheets: { 'Precos' => [[header...], [row...], ...] }
  def xlsx(sheets)
    entries = { 'xl/workbook.xml' => workbook_xml(sheets.keys), 'xl/_rels/workbook.xml.rels' => workbook_rels(sheets.size) }
    shared = []
    sheets.each_with_index do |(_name, rows), index|
      entries["xl/worksheets/sheet#{index + 1}.xml"] = sheet_xml(rows, shared)
    end
    entries['xl/sharedStrings.xml'] = shared_strings_xml(shared)
    zip_with(entries)
  end

  def workbook_xml(names)
    sheets = names.each_with_index.map do |name, index|
      %(<sheet name="#{name}" sheetId="#{index + 1}" r:id="rId#{index + 1}"/>)
    end.join
    %(<?xml version="1.0"?><workbook xmlns="#{SS}" xmlns:r="#{REL}"><sheets>#{sheets}</sheets></workbook>)
  end

  def workbook_rels(count)
    rels = (1..count).map { |i| %(<Relationship Id="rId#{i}" Target="worksheets/sheet#{i}.xml"/>) }.join
    %(<?xml version="1.0"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">#{rels}</Relationships>)
  end

  def sheet_xml(rows, shared)
    row_xml = rows.each_with_index.map do |cells, index|
      columns = cells.each_with_index.map { |value, column| cell_xml(shared, value, index + 1, column) }.join
      %(<row r="#{index + 1}">#{columns}</row>)
    end.join
    %(<?xml version="1.0"?><worksheet xmlns="#{SS}"><sheetData>#{row_xml}</sheetData></worksheet>)
  end

  def cell_xml(shared, value, row, column)
    reference = "#{('A'.ord + column).chr}#{row}"
    if value.to_s.match?(/\A[a-zA-Z]/)
      index = shared.index(value) || ((shared << value).size - 1)
      %(<c r="#{reference}" t="s"><v>#{index}</v></c>)
    else
      %(<c r="#{reference}"><v>#{value}</v></c>)
    end
  end

  def shared_strings_xml(values)
    items = values.map { |value| "<si><t>#{value}</t></si>" }.join
    %(<?xml version="1.0"?><sst xmlns="#{SS}">#{items}</sst>)
  end

  # --- generic -------------------------------------------------------------

  def zip_with(entries)
    file = File.join(dir, "pkg-#{entries.hash.abs}.zip")
    FileUtils.rm_f(file)
    Zip::File.open(file, create: true) do |zip|
      entries.each { |name, content| zip.get_output_stream(name) { |io| io.write(content) } }
    end
    file
  end

  def zip_bomb(entries)
    file = File.join(dir, 'bomb.zip')
    FileUtils.rm_f(file)
    Zip::File.open(file, create: true) do |zip|
      entries.times { |i| zip.get_output_stream("xl/worksheets/sheet#{i}.xml") { |io| io.write('<x/>') } }
    end
    file
  end

  def legacy_office
    ole = "\xD0\xCF\x11\xE0\xA1\xB1\x1A\xE1".b + ("\x00" * 800)
    ole[546, 4] = 'jbjb'.b
    path('legacy.doc', ole + ('x' * 100))
  end

  def pdf(path_to_copy)
    path('copy.pdf', File.binread(path_to_copy))
  end

  def scanned_pdf
    file = File.join(dir, 'scanned.pdf')
    Prawn::Document.generate(file) { stroke_rectangle [100, 100], 150, 50 }
    file
  end
end
