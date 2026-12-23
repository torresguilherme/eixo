require 'rails_helper'

RSpec.describe CanonicalMoney do
  let(:account) { create(:account) }
  let(:finance_account) { create(:finance_account, account: account) }

  def entry(amount)
    build(:finance_transaction, account: account, finance_account: finance_account, amount: amount)
  end

  it 'accepts the decimal string the app sends and keeps every cent' do
    record = entry('1500.50')
    record.save!

    expect(record.reload.amount).to eq(BigDecimal('1500.50'))
  end

  it 'accepts numbers from older clients' do
    expect(entry(1500.5)).to be_valid
  end

  it 'refuses Brazilian formatting instead of saving 1.500,00 as 1,50' do
    record = entry('1.500,00')

    expect(record).not_to be_valid
    expect(record.errors[:amount]).to include(I18n.t('money.invalid_format'))
  end

  it 'refuses a currency symbol instead of saving zero' do
    expect(entry('R$ 10')).not_to be_valid
  end

  it 'applies to every money field, such as a deal value and a proposal item price' do
    deal = build(:deal, account: account, value: '2.000,00')
    item = ProposalItem.new(unit_price: '1,5')

    deal.valid?
    item.valid?
    expect(deal.errors[:value]).to include(I18n.t('money.invalid_format'))
    expect(item.errors[:unit_price]).to include(I18n.t('money.invalid_format'))
  end
end
