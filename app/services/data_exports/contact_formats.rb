require 'zip'

class DataExports::ContactFormats
  MAX_ROWS = 1000
  TYPES = {
    'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'pdf' => 'application/pdf'
  }.freeze

  SPREADSHEET_NS = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main'.freeze
  OFFICE_REL_NS = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships'.freeze
  PACKAGE_REL_NS = 'http://schemas.openxmlformats.org/package/2006/relationships'.freeze

  WORKBOOK_PARTS = {
    '[Content_Types].xml' => <<~XML,
      <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
        <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
        <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
        <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
      </Types>
    XML
    '_rels/.rels' => <<~XML,
      <Relationships xmlns="#{PACKAGE_REL_NS}">
        <Relationship Id="rId1" Type="#{OFFICE_REL_NS}/officeDocument" Target="xl/workbook.xml"/>
      </Relationships>
    XML
    'xl/workbook.xml' => <<~XML,
      <workbook xmlns="#{SPREADSHEET_NS}" xmlns:r="#{OFFICE_REL_NS}">
        <sheets><sheet name="Contacts" sheetId="1" r:id="rId1"/></sheets>
      </workbook>
    XML
    'xl/_rels/workbook.xml.rels' => <<~XML
      <Relationships xmlns="#{PACKAGE_REL_NS}">
        <Relationship Id="rId1" Type="#{OFFICE_REL_NS}/worksheet" Target="worksheets/sheet1.xml"/>
      </Relationships>
    XML
  }.freeze

  def initialize(format)
    @format = format
  end

  def convert(source, path, separator:)
    source.read(3) # The contact CSV always begins with a UTF-8 BOM.
    source.set_encoding(Encoding::UTF_8)
    rows = CSV.new(source, col_sep: separator)

    @format == 'xlsx' ? write_workbook(path, rows) : write_pdf(path, rows)
  end

  private

  def write_workbook(path, rows)
    Zip::OutputStream.open(path) do |zip|
      WORKBOOK_PARTS.each do |entry, xml|
        zip.put_next_entry(entry)
        zip.write(xml)
      end
      zip.put_next_entry('xl/worksheets/sheet1.xml')
      zip.write(%(<worksheet xmlns="#{SPREADSHEET_NS}"><sheetData>))
      rows.each { |row| write_sheet_row(zip, row) }
      zip.write('</sheetData></worksheet>')
    end
  end

  def write_sheet_row(zip, row)
    zip.write('<row>')
    row.each do |value|
      text = ERB::Util.html_escape(value.to_s.gsub(/[[:cntrl:]&&[^\t\n\r]]/, ''))
      zip.write(%(<c t="inlineStr"><is><t xml:space="preserve">#{text}</t></is></c>))
    end
    zip.write('</row>')
  end

  def write_pdf(path, rows)
    columns = rows.shift
    Prawn::Document.generate(path, page_size: 'A4') do |pdf|
      pdf.text I18n.t('hosted_demo.contacts_pdf_title'), size: 18, style: :bold
      rows.each do |row|
        pdf.move_down(10)
        columns.zip(row).each do |label, value|
          pdf.text "#{pdf_text(label)}: #{pdf_text(value)}", size: 10
        end
      end
    end
  end

  def pdf_text(value)
    value.to_s.encode(Encoding::Windows_1252, undef: :replace, invalid: :replace, replace: '?').encode(Encoding::UTF_8)
  end
end
