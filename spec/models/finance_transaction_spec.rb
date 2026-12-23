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

    it 'clears paid_at when the transaction leaves the paid status' do
      transaction = create(:finance_transaction, status: 'paid')

      transaction.update!(status: 'planned', change_reason: 'Marcado por engano')

      expect(transaction.paid_at).to be_nil
    end
  end

  describe 'finance category kind' do
    let(:account) { create(:account) }
    let(:finance_account) { create(:finance_account, account: account) }

    it 'rejects a category that does not match the transaction kind' do
      category = create(:finance_category, account: account, kind: 'expense')
      transaction = build(:finance_transaction, account: account, finance_account: finance_account,
                                                kind: 'income', finance_category: category)

      expect(transaction).not_to be_valid
      expect(transaction.errors[:finance_category]).to be_present
    end

    it 'accepts a both-kind category for any kind' do
      category = create(:finance_category, account: account, kind: 'both')
      transaction = build(:finance_transaction, account: account, finance_account: finance_account,
                                                kind: 'expense', finance_category: category)

      expect(transaction).to be_valid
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

  describe 'money rules' do
    let(:account) { create(:account) }
    let(:finance_account) { create(:finance_account, account: account) }
    let(:user) { create(:user, account: account) }

    def create_entry(**attributes)
      create(:finance_transaction, account: account, finance_account: finance_account, **attributes)
    end

    it 'needs an amount above zero for a new entry' do
      entry = build(:finance_transaction, account: account, finance_account: finance_account, amount: 0)

      expect(entry).not_to be_valid
    end

    it 'still saves an older zero entry when another field changes' do
      entry = create_entry
      entry.update_column(:amount, 0) # rubocop:disable Rails/SkipsModelValidations

      expect(entry.reload.update(description: 'Ajuste')).to be(true)
    end

    describe 'history' do
      before { Current.user = user }
      after { Current.reset }

      it 'records the creation, each change of a money field and the deletion, with who did it' do
        entry = create_entry(amount: '1500.50', status: 'planned')
        entry.update!(amount: '1200.00', status: 'canceled')
        entry.update!(notes: 'not tracked')
        entry.update!(status: 'planned')
        entry_id = entry.id
        entry.destroy!

        changes = FinanceTransactionChange.where(finance_transaction_id: entry_id).chronological
        expect(changes.map(&:action)).to eq(%w[created updated updated destroyed])
        expect(changes.first.changed_fields['amount']).to eq([nil, '1500.50'])
        expect(changes.second.changed_fields['amount']).to eq(%w[1500.50 1200.00])
        expect(changes.second.changed_fields['status']).to eq(%w[planned canceled])
        expect(changes.last.changed_fields['amount']).to eq(['1200.00', nil])
        expect(changes.map(&:user_id).uniq).to eq([user.id])
      end

      it 'leaves no history behind when the whole account is deleted' do
        create_entry

        expect { account.destroy! }.to change(FinanceTransactionChange, :count).to(0)
      end
    end

    describe '#deletable?' do
      it 'allows deleting a planned entry only' do
        expect(create_entry(status: 'planned')).to be_deletable
        expect(create_entry(status: 'paid')).not_to be_deletable
      end
    end
  end
end
