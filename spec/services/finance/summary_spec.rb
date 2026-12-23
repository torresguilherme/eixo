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

    expect(summary[:income]).to include(planned: 50.0, paid: 100.0, total: 150.0, planned_count: 1)
    expect(summary[:expense]).to include(planned: 0.0, paid: 30.0, total: 30.0, overdue: 0.0)
    expect(summary[:balance][:total]).to eq(120.0)
  end

  it 'keeps the realized balance apart from what is still planned' do
    balance = described_class.new(account).as_json[:balance]

    expect(balance[:realized]).to eq(70.0)
    expect(balance[:projected]).to eq(120.0)
  end

  it 'breaks the balance down by financial account' do
    summary = described_class.new(account).as_json
    entry = summary[:by_account].find { |item| item[:id] == finance_account.id }

    # Only the 100 received and the 30 paid moved money; the 50 still planned does not.
    expect(entry[:income]).to eq(100.0)
    expect(entry[:expense]).to eq(30.0)
    expect(entry[:planned_income]).to eq(50.0)
    expect(entry[:balance]).to eq(1070.0)
    expect(entry[:projected_balance]).to eq(1120.0)
  end

  it 'limits the totals to one financial account' do
    other = create(:finance_account, account: account)
    create(:finance_transaction, account: account, finance_account: other, kind: 'income', status: 'paid', amount: 7)

    expect(described_class.new(account, finance_account_id: other.id).as_json[:balance][:realized]).to eq(7.0)
    expect(described_class.new(account).as_json[:balance][:realized]).to eq(77.0)
  end

  it 'opens on the currency of the chosen account' do
    dollars = create(:finance_account, account: account, currency: 'USD')

    expect(described_class.new(account, finance_account_id: dollars.id).as_json[:currency]).to eq('USD')
  end

  it 'filters the totals by period' do
    summary = described_class.new(account, start_date: Time.zone.today + 1, end_date: Time.zone.today + 2).as_json

    expect(summary[:income][:total]).to eq(0.0)
    expect(summary[:expense][:total]).to eq(0.0)
  end

  describe 'multi-currency' do
    let!(:usd_account) { create(:finance_account, account: account, currency: 'USD') }

    before do
      create(:finance_transaction, account: account, finance_account: usd_account,
                                   kind: 'income', status: 'paid', amount: 999, due_date: Time.zone.today)
    end

    it 'lists every currency without summing them together' do
      summary = described_class.new(account, currency: 'BRL').as_json

      expect(summary[:currency]).to eq('BRL')
      expect(summary[:income][:paid]).to eq(100.0)
      expect(summary[:available_currencies]).to match_array(%w[BRL USD])
      expect(summary[:mixed_currency]).to be(true)
    end

    it 'scopes the totals and breakdown to the requested currency' do
      summary = described_class.new(account, currency: 'usd').as_json

      expect(summary[:currency]).to eq('USD')
      expect(summary[:income][:paid]).to eq(999.0)
      expect(summary[:by_account].pluck(:id)).to eq([usd_account.id])
    end

    it 'defaults to the currency with the most entries' do
      summary = described_class.new(account).as_json

      expect(summary[:currency]).to eq('BRL')
      expect(summary[:income][:paid]).to eq(100.0)
    end

    it 'treats a blank account currency as the default' do
      blank_account = create(:finance_account, account: account, currency: nil)
      create(:finance_transaction, account: account, finance_account: blank_account,
                                   kind: 'income', status: 'paid', amount: 7, due_date: Time.zone.today)

      summary = described_class.new(account, currency: 'BRL').as_json

      expect(summary[:income][:paid]).to eq(107.0)
      expect(summary[:available_currencies]).to include('BRL')
    end

    it 'counts currency-less accounts when choosing the dominant currency' do
      other_account = create(:account)
      blank_account = create(:finance_account, account: other_account, currency: nil)
      usd_account = create(:finance_account, account: other_account, currency: 'USD')
      create(:finance_transaction, account: other_account, finance_account: usd_account,
                                   kind: 'income', status: 'paid', amount: 5, due_date: Time.zone.today)
      3.times do
        create(:finance_transaction, account: other_account, finance_account: blank_account,
                                     kind: 'income', status: 'paid', amount: 5, due_date: Time.zone.today)
      end

      expect(described_class.new(other_account).as_json[:currency]).to eq('BRL')
    end
  end
end
