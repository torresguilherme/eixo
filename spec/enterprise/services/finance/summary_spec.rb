require 'rails_helper'

RSpec.describe Finance::Summary do
  let(:account) { create(:account) }
  let(:finance_account) { create(:finance_account, account: account, opening_balance: 1000) }

  before do
    create(:finance_transaction, account: account, finance_account: finance_account,
                                 kind: 'income', status: 'paid', amount: 100, due_date: Time.zone.today)
    create(:finance_transaction, account: account, finance_account: finance_account,
                                 kind: 'income', status: 'planned', amount: 50, due_date: Time.zone.today)
    create(:finance_transaction, account: account, finance_account: finance_account,
                                 kind: 'expense', status: 'paid', amount: 30, due_date: Time.zone.today)
  end

  it 'totals income and expense by status' do
    summary = described_class.new(account).as_json

    expect(summary[:income]).to eq({ planned: 50.0, paid: 100.0, total: 150.0 })
    expect(summary[:expense]).to eq({ planned: 0.0, paid: 30.0, total: 30.0 })
    expect(summary[:balance][:total]).to eq(120.0)
  end

  it 'breaks the balance down by financial account' do
    summary = described_class.new(account).as_json
    entry = summary[:by_account].find { |item| item[:id] == finance_account.id }

    expect(entry[:income]).to eq(150.0)
    expect(entry[:expense]).to eq(30.0)
    expect(entry[:balance]).to eq(1120.0)
  end

  it 'filters the totals by period' do
    summary = described_class.new(account, start_date: Time.zone.today + 1, end_date: Time.zone.today + 2).as_json

    expect(summary[:income][:total]).to eq(0.0)
    expect(summary[:expense][:total]).to eq(0.0)
  end
end
