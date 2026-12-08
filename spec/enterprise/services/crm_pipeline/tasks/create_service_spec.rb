require 'rails_helper'

RSpec.describe CrmPipeline::Tasks::CreateService do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, assignee: agent) }

  before { account.enable_features!('crm_pipeline') }

  describe '#perform' do
    it 'creates a task on the deal for the given title' do
      task = described_class.new(account: account, deal: deal, title: 'Call the customer').perform

      expect(task).to be_persisted
      expect(task.deal).to eq(deal)
      expect(task.title).to eq('Call the customer')
    end

    it 'defaults the assignee to the deal owner' do
      task = described_class.new(account: account, deal: deal, title: 'Call the customer').perform

      expect(task.assignee).to eq(agent)
    end

    it 'prefers an explicit assignee over the deal owner' do
      other = create(:user, account: account)

      task = described_class.new(account: account, deal: deal, title: 'Call', assignee_id: other.id).perform

      expect(task.assignee).to eq(other)
    end

    it 'stamps the automation rule that created it while a rule is running' do
      rule = create(:automation_rule, account: account, event_name: 'deal_stage_changed')
      Current.executed_by = rule

      task = described_class.new(account: account, deal: deal, title: 'Call').perform

      expect(task.automation_rule).to eq(rule)
    ensure
      Current.reset
    end
  end
end
