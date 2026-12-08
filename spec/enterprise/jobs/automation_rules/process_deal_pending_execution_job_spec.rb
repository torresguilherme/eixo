require 'rails_helper'

RSpec.describe AutomationRules::ProcessDealPendingExecutionJob do
  let(:account) { create(:account).tap { |account| account.enable_features!('crm_pipeline', 'delayed_automations') } }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }
  let(:actions) { [{ 'action_name' => 'add_private_note', 'action_params' => ['nudge'] }] }
  let(:rule) { create(:automation_rule, account: account, event_name: 'deal_stage_changed', execution_delay: 60, actions: actions, conditions: []) }

  let!(:row) do
    create(:deal_automation_pending_execution, account: account, deal: deal, automation_rule: rule,
                                               due_at: 1.minute.ago, episode_key: "stage:#{stage.id}")
  end

  it 'executes the actions and marks the row executed' do
    described_class.perform_now(row)

    expect(row.reload).to be_executed
  end

  it 'skips when the rule is inactive' do
    rule.update!(active: false)

    described_class.perform_now(row)

    expect(row.reload).to be_skipped
    expect(row.skip_reason).to eq('rule_inactive')
  end

  it 'skips when the deal left the armed stage' do
    next_stage = create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open')
    deal.update!(pipeline_stage: next_stage)

    described_class.perform_now(row)

    expect(row.reload).to be_skipped
    expect(row.skip_reason).to eq('episode_moved')
  end

  it 'skips when the conditions no longer match' do
    rule.update!(conditions: [{ 'attribute_key' => 'deal_value', 'filter_operator' => 'equal_to', 'values' => ['1'], 'query_operator' => nil }])
    deal.update!(value: 9999)

    described_class.perform_now(row)

    expect(row.reload).to be_skipped
    expect(row.skip_reason).to eq('conditions_changed')
  end

  it 'skips an expired row' do
    row.update!(due_at: 5.days.ago)

    described_class.perform_now(row)

    expect(row.reload).to be_skipped
    expect(row.skip_reason).to eq('expired')
  end

  it 'leaves the row pending when the account has delayed automations disabled' do
    account.disable_features!('delayed_automations')

    described_class.perform_now(row)

    expect(row.reload).to be_pending
  end
end
