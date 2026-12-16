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

    it 'prefers the finance account in the proposal currency' do
      proposal = create(:proposal, account: account, currency: 'USD')
      charge = create(:pix_charge, account: account, proposal: proposal, status: :paid)
      dollar = create(:finance_account, account: account, name: 'Dólar', currency: 'USD')
      create(:finance_account, account: account, name: 'Real', currency: 'BRL')

      transaction = described_class.new(pix_charge: charge).perform

      expect(transaction.finance_account).to eq(dollar)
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

    it 'skips when the account has no finance account to receive the money' do
      charge = create(:pix_charge, account: account, status: :paid)
      expect(described_class.new(pix_charge: charge).perform).to be_nil
      expect(charge.reload.finance_transaction).to be_nil
    end

    it 'skips an unpaid charge even with a receiving account' do
      create(:finance_account, account: account)
      charge = create(:pix_charge, account: account)

      expect(described_class.new(pix_charge: charge).perform).to be_nil
      expect(charge.reload.finance_transaction).to be_nil
    end
  end
end
