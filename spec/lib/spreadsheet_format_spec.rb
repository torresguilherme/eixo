require 'rails_helper'

RSpec.describe SpreadsheetFormat do
  it 'follows the spreadsheet of the country' do
    expect([described_class.separator('pt_BR'), described_class.decimal(1234.5, 'pt_BR')]).to eq([';', '1234,50'])
    expect([described_class.separator('en'), described_class.decimal(1234.5, 'en')]).to eq([',', '1234.50'])
  end
end
