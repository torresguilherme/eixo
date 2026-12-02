require 'rails_helper'

RSpec.describe FinanceTransaction, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:finance_account) }
    it { is_expected.to belong_to(:finance_category).optional }
    it { is_expected.to belong_to(:contact).optional }
    it { is_expected.to belong_to(:deal).optional }
  end

  describe 'status timestamps' do
    it 'stamps paid_at when the transaction is marked as paid' do
      transaction = create(:finance_transaction)
      transaction.update!(status: 'paid')

      expect(transaction.paid_at).to be_present
    end
  end

  describe '#signed_amount' do
    it 'is positive for income and negative for expense' do
      income = create(:finance_transaction, kind: 'income', amount: 100)
      expense = create(:finance_transaction, kind: 'expense', amount: 40, account: income.account, finance_account: income.finance_account)

      expect(income.signed_amount).to eq(100)
      expect(expense.signed_amount).to eq(-40)
    end
  end

  describe 'validations' do
    it 'rejects a finance account from another account' do
      transaction = build(:finance_transaction, account: create(:account), finance_account: create(:finance_account))

      expect(transaction).not_to be_valid
      expect(transaction.errors[:finance_account]).to be_present
    end

    it 'rejects a contact from another account' do
      account = create(:account)
      transaction = build(:finance_transaction, account: account, finance_account: create(:finance_account, account: account))
      transaction.contact = create(:contact)

      expect(transaction).not_to be_valid
      expect(transaction.errors[:contact]).to be_present
    end
  end
end
