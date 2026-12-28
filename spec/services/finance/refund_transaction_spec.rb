require 'rails_helper'

RSpec.describe Finance::RefundTransaction do
  it 'returns the existing refund even when it exhausted the refundable balance' do
    transaction = create(:finance_transaction, status: 'paid', amount: 100)
    user = create(:user, account: transaction.account)
    attributes = { amount: 100, reason: 'Cancelamento', idempotency_key: 'refund-1' }

    original = described_class.new(transaction: transaction, user: user, attributes: attributes).perform
    retry_entry = described_class.new(transaction: FinanceTransaction.find(transaction.id), user: user, attributes: attributes).perform

    expect(retry_entry).to eq(original)
    expect(transaction.reversals.reload).to contain_exactly(original)
    expect(transaction.refundable?).to be(false)
  end
end
