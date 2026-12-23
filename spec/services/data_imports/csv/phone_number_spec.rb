require 'rails_helper'

RSpec.describe DataImports::Csv::PhoneNumber do
  let(:brazilian) { build(:account, locale: 'pt_BR') }
  let(:other) { build(:account, locale: 'en') }

  {
    '81999990001' => '+5581999990001', '(81) 99999-0001' => '+5581999990001', '081 99999-0001' => '+5581999990001',
    '81 3333-0001' => '+558133330001', '5581999990001' => '+5581999990001', '+55 81 99999-0001' => '+5581999990001',
    '+1 (202) 555-0123' => '+12025550123', "'+5581999990001" => '+5581999990001'
  }.each do |typed, expected|
    it "reads #{typed} as #{expected} in a Brazilian account" do
      expect(described_class.normalize(typed, brazilian)).to eq(expected)
    end
  end

  %w[999990001 8199990001 12025550123].each do |typed|
    it "refuses #{typed} instead of guessing" do
      expect { described_class.normalize(typed, brazilian) }.to raise_error(CustomExceptions::DataImport::InvalidCsvError)
    end
  end

  it 'only adds the plus sign elsewhere' do
    expect(described_class.normalize('12025550123', other)).to eq('+12025550123')
  end
end
