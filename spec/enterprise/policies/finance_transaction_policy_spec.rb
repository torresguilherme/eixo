require 'rails_helper'

RSpec.describe FinanceTransactionPolicy, type: :policy do
  subject(:policy) { described_class }

  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:transaction) { create(:finance_transaction, account: account) }

  let(:administrator_context) do
    { user: administrator, account: account, account_user: account.account_users.find_by(user: administrator) }
  end
  let(:agent_context) do
    { user: agent, account: account, account_user: account.account_users.find_by(user: agent) }
  end

  permissions :index?, :show?, :summary? do
    context 'when administrator' do
      it { expect(policy).to permit(administrator_context, transaction) }
    end

    context 'when agent' do
      it { expect(policy).to permit(agent_context, transaction) }
    end
  end

  # Moving money (creating or editing an entry) is an administrative action.
  permissions :create?, :update?, :destroy? do
    context 'when administrator' do
      it { expect(policy).to permit(administrator_context, transaction) }
    end

    context 'when agent' do
      it { expect(policy).not_to permit(agent_context, transaction) }
    end
  end
end
