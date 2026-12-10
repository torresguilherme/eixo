require 'rails_helper'

RSpec.describe PipelineStagePolicy, type: :policy do
  subject(:pipeline_stage_policy) { described_class }

  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:pipeline_stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }

  let(:administrator_context) do
    { user: administrator, account: account, account_user: account.account_users.find_by(user: administrator) }
  end
  let(:agent_context) do
    { user: agent, account: account, account_user: account.account_users.find_by(user: agent) }
  end

  permissions :index?, :show? do
    context 'when administrator' do
      it { expect(pipeline_stage_policy).to permit(administrator_context, pipeline_stage) }
    end

    context 'when agent' do
      it { expect(pipeline_stage_policy).to permit(agent_context, pipeline_stage) }
    end
  end

  permissions :create?, :update?, :destroy? do
    context 'when administrator' do
      it { expect(pipeline_stage_policy).to permit(administrator_context, pipeline_stage) }
    end

    context 'when agent' do
      it { expect(pipeline_stage_policy).not_to permit(agent_context, pipeline_stage) }
    end
  end
end
