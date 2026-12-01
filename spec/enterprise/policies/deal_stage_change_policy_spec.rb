require 'rails_helper'

RSpec.describe DealStageChangePolicy, type: :policy do
  subject(:deal_stage_change_policy) { described_class }

  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:deal) { create(:deal, account: account) }
  let(:deal_stage_change) { create(:deal_stage_change, deal: deal, account: account) }

  let(:administrator_context) do
    { user: administrator, account: account, account_user: account.account_users.find_by(user: administrator) }
  end
  let(:agent_context) do
    { user: agent, account: account, account_user: account.account_users.find_by(user: agent) }
  end

  permissions :index? do
    context 'when administrator' do
      it { expect(deal_stage_change_policy).to permit(administrator_context, deal_stage_change) }
    end

    context 'when agent' do
      it { expect(deal_stage_change_policy).to permit(agent_context, deal_stage_change) }
    end
  end
end
