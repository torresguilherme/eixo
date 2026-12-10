require 'rails_helper'

RSpec.describe PipelinePolicy, type: :policy do
  subject(:pipeline_policy) { described_class }

  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:pipeline) { create(:pipeline, account: account) }

  let(:administrator_context) do
    { user: administrator, account: account, account_user: account.account_users.find_by(user: administrator) }
  end
  let(:agent_context) do
    { user: agent, account: account, account_user: account.account_users.find_by(user: agent) }
  end

  permissions :index?, :show? do
    context 'when administrator' do
      it { expect(pipeline_policy).to permit(administrator_context, pipeline) }
    end

    context 'when agent' do
      it { expect(pipeline_policy).to permit(agent_context, pipeline) }
    end
  end

  permissions :create?, :update?, :destroy? do
    context 'when administrator' do
      it { expect(pipeline_policy).to permit(administrator_context, pipeline) }
    end

    context 'when agent' do
      it { expect(pipeline_policy).not_to permit(agent_context, pipeline) }
    end
  end
end
