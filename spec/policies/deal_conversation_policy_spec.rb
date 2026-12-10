require 'rails_helper'

RSpec.describe DealConversationPolicy, type: :policy do
  subject(:deal_conversation_policy) { described_class }

  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:deal) { create(:deal, account: account) }
  let(:deal_conversation) { create(:deal_conversation, account: account, deal: deal) }

  let(:administrator_context) do
    { user: administrator, account: account, account_user: account.account_users.find_by(user: administrator) }
  end
  let(:agent_context) do
    { user: agent, account: account, account_user: account.account_users.find_by(user: agent) }
  end

  permissions :index?, :create?, :destroy? do
    context 'when administrator' do
      it { expect(deal_conversation_policy).to permit(administrator_context, deal_conversation) }
    end

    context 'when agent' do
      it { expect(deal_conversation_policy).to permit(agent_context, deal_conversation) }
    end
  end
end
