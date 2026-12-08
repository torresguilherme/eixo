require 'rails_helper'

RSpec.describe DealAutomationPendingExecution do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }
  let(:rule) { create(:automation_rule, account: account, event_name: 'deal_stage_changed', execution_delay: 60) }

  before { account.enable_features!('crm_pipeline', 'delayed_automations') }

  describe '.schedule' do
    it 'arms a pending row due after the rule delay' do
      row = described_class.schedule(rule: rule, deal: deal, event: 'deal_stage_changed')

      expect(row).to be_pending
      expect(row.due_at).to be_within(1.minute).of(60.minutes.from_now)
      expect(row.episode_key).to eq("stage:#{stage.id}")
    end

    it 'keys the episode on the closed status for deal_closed' do
      lost = create(:deal, :lost, account: account, pipeline: pipeline)
      closed_rule = create(:automation_rule, account: account, event_name: 'deal_closed', execution_delay: 30)

      row = described_class.schedule(rule: closed_rule, deal: lost, event: 'deal_closed')

      expect(row.episode_key).to eq('closed:lost')
    end

    it 'does not arm a second row for the same episode' do
      described_class.schedule(rule: rule, deal: deal, event: 'deal_stage_changed')

      expect do
        described_class.schedule(rule: rule, deal: deal, event: 'deal_stage_changed')
      end.not_to change(described_class, :count)
    end
  end

  describe '#claim!' do
    it 'moves a due pending row into processing' do
      row = create(:deal_automation_pending_execution, account: account, deal: deal, automation_rule: rule, due_at: 1.minute.ago)

      expect(row.claim!).to be(true)
      expect(row.reload).to be_processing
    end

    it 'refuses a row that is not due yet' do
      row = create(:deal_automation_pending_execution, account: account, deal: deal, automation_rule: rule, due_at: 1.hour.from_now)

      expect(row.claim!).to be(false)
      expect(row.reload).to be_pending
    end
  end

  describe '#episode_current?' do
    it 'is true while the deal stays in the armed stage' do
      row = described_class.schedule(rule: rule, deal: deal, event: 'deal_stage_changed')

      expect(row.episode_current?).to be(true)
    end

    it 'is false once the deal moves to another stage' do
      row = described_class.schedule(rule: rule, deal: deal, event: 'deal_stage_changed')
      next_stage = create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open')
      deal.update!(pipeline_stage: next_stage)

      expect(row.reload.episode_current?).to be(false)
    end
  end
end
