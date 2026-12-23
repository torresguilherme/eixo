require 'rails_helper'

RSpec.describe Finance::RecordPixIncome do
  let(:account) { create(:account) }

  describe '#perform' do
    it 'creates a paid income transaction linked to the charge' do
      proposal = create(:proposal, account: account, currency: 'BRL')
      charge = create(:pix_charge, account: account, proposal: proposal, amount: 300, description: 'Sinal 50%', status: :paid)
      finance_account = create(:finance_account, account: account)

      transaction = described_class.new(pix_charge: charge).perform

      expect(transaction).to be_income
      expect(transaction).to be_paid
      expect(transaction.amount).to eq(300)
      expect(transaction.description).to eq('Sinal 50%')
      expect(transaction.finance_account).to eq(finance_account)
      expect(charge.reload.finance_transaction).to eq(transaction)
    end

    it 'falls back to the contact name when the charge has no description' do
      contact = create(:contact, account: account, name: 'Maria Souza')
      charge = create(:pix_charge, account: account, contact: contact, description: '', status: :paid)
      create(:finance_account, account: account)

      transaction = described_class.new(pix_charge: charge).perform

      expect(transaction.description).to eq('Pix · Maria Souza')
    end

    it 'records a legacy Pix from a foreign-currency proposal in BRL' do
      proposal = create(:proposal, account: account, currency: 'USD')
      charge = create(:pix_charge, account: account, proposal: proposal, status: :paid)
      create(:finance_account, account: account, name: 'Dólar', currency: 'USD')
      real = create(:finance_account, account: account, name: 'Real', currency: 'BRL')

      transaction = described_class.new(pix_charge: charge).perform

      expect(transaction.finance_account).to eq(real)
    end

    it 'defaults to the BRL account when the charge has no proposal currency hint' do
      charge = create(:pix_charge, account: account, status: :paid)
      create(:finance_account, account: account, name: 'Dólar', currency: 'USD')
      real = create(:finance_account, account: account, name: 'Real', currency: 'BRL')

      transaction = described_class.new(pix_charge: charge).perform

      expect(transaction.finance_account).to eq(real)
    end

    it 'keeps the linked transaction when called again for the same charge' do
      charge = create(:pix_charge, account: account, status: :paid)
      create(:finance_account, account: account)
      transaction = described_class.new(pix_charge: charge).perform

      expect { described_class.new(pix_charge: charge).perform }
        .not_to(change { account.finance_transactions.count })
      expect(charge.reload.finance_transaction).to eq(transaction)
    end

    it 'preserves a recorded amount and rejects a move to an account in another currency' do
      charge = create(:pix_charge, account: account, status: :paid)
      create(:finance_account, account: account, currency: 'BRL')
      foreign_account = create(:finance_account, account: account, currency: 'USD')
      transaction = described_class.new(pix_charge: charge).perform

      expect(transaction.update(amount: charge.amount + 1)).to be(false)
      expect(transaction.reload.update(finance_account: foreign_account)).to be(false)
      expect(transaction.reload.update(description: 'Recebimento confirmado')).to be(true)
      expect(transaction.amount).to eq(charge.amount)
    end

    it 'uses the account reporting date for a Pix confirmed around midnight UTC' do
      account.update!(reporting_timezone: 'America/Sao_Paulo')
      paid_at = Time.utc(2026, 12, 20, 0, 30)
      charge = create(:pix_charge, account: account, status: :paid, paid_at: paid_at)
      create(:finance_account, account: account)

      transaction = described_class.new(pix_charge: charge).perform

      expect(transaction.due_date).to eq(Date.new(2026, 12, 19))
      expect(transaction.paid_at).to eq(paid_at)
    end

    it 'leaves the receipt pending reconciliation when only a foreign-currency account exists' do
      create(:finance_account, account: account, currency: 'USD')
      charge = create(:pix_charge, account: account, status: :paid)
      expect(described_class.new(pix_charge: charge).perform).to be_nil
      expect(charge.reload.finance_transaction).to be_nil
    end

    it 'opens the default account when the first payment of a new company arrives' do
      account.enable_features!('finance')
      charge = create(:pix_charge, account: account, amount: 300, status: :paid)

      transaction = described_class.new(pix_charge: charge).perform

      expect(transaction).to be_paid
      expect(account.finance_accounts.sole).to have_attributes(currency: 'BRL', kind: 'cash')
      expect(transaction.finance_account).to eq(account.finance_accounts.sole)
    end

    it 'opens no account while Finance is turned off' do
      account.disable_features!('finance')
      charge = create(:pix_charge, account: account, status: :paid)

      expect(described_class.new(pix_charge: charge).perform).to be_nil
      expect(account.finance_accounts).to be_empty
    end

    it 'skips an unpaid charge even with a receiving account' do
      create(:finance_account, account: account)
      charge = create(:pix_charge, account: account)

      expect(described_class.new(pix_charge: charge).perform).to be_nil
      expect(charge.reload.finance_transaction).to be_nil
    end
  end
end
