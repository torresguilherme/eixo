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

  permissions :index?, :show?, :summary?, :create?, :update?, :destroy? do
    it { expect(policy).to permit(administrator_context, transaction) }
    it { expect(policy).to permit(agent_context, transaction) }
  end
end
