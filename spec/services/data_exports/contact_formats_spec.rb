require 'rails_helper'

RSpec.describe DataExports::ContactFormats do
  let(:csv) { StringIO.new("\uFEFFname,email\nJoão & Ana,example@example.test\n=1+1,\n".b) }

  it 'writes text cells with the original accents and without spreadsheet formulas' do
    Tempfile.create(['contacts', '.xlsx']) do |artifact|
      described_class.new('xlsx').convert(csv, artifact.path, separator: ',')

      Zip::File.open(artifact.path) do |file|
        sheet = Nokogiri::XML(file.read('xl/worksheets/sheet1.xml'), &:strict)
        expect(sheet.xpath('//*[local-name()="t"]').map(&:text)).to include('João & Ana', '=1+1')
        expect(sheet.xpath('//*[local-name()="f"]')).to be_empty
      end
    end
  end

  it 'creates a legible PDF with contact information' do
    Tempfile.create(['contacts', '.pdf']) do |artifact|
      described_class.new('pdf').convert(csv, artifact.path, separator: ',')

      require 'pdf/reader'
      expect(PDF::Reader.new(artifact.path).pages.first.text).to include('João & Ana', 'example@example.test')
    end
  end
end
