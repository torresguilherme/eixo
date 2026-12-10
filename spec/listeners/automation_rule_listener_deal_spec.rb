require 'rails_helper'

describe AutomationRuleListener do
  let(:listener) { described_class.instance }
  let(:account) { create(:account) }
  let(:deal) { create(:deal, account: account) }
  let(:action_service) { instance_double(AutomationRules::DealActionService, perform: true) }
  let!(:rule) do
    account.enable_features!('crm_pipeline')
    create(:automation_rule, account: account, event_name: 'deal_won', conditions: [],
                             actions: [{ 'action_name' => 'create_task', 'action_params' => ['Pós-venda'] }])
  end

  before { allow(AutomationRules::DealActionService).to receive(:new).and_return(action_service) }

  def event(**data)
    Events::Base.new('deal_won', Time.zone.now, { deal: deal }.merge(data))
  end

  it 'runs the matching deal rules' do
    listener.deal_won(event)

    expect(AutomationRules::DealActionService).to have_received(:new).with(rule, deal)
  end

  it 'ignores changes made by an automation, so rules cannot loop' do
    listener.deal_won(event(performed_by: rule))

    expect(AutomationRules::DealActionService).not_to have_received(:new)
  end

  it 'ignores deal events when CRM is switched off' do
    account.disable_features!('crm_pipeline')
    listener.deal_won(event)

    expect(AutomationRules::DealActionService).not_to have_received(:new)
  end

  it 'skips rules whose conditions do not match' do
    rule.update!(conditions: [{ 'attribute_key' => 'pipeline_id', 'filter_operator' => 'equal_to', 'values' => ['0'] }])
    listener.deal_won(event)

    expect(AutomationRules::DealActionService).not_to have_received(:new)
  end

  it 'checks the stage the deal entered with the event, even if it has moved on since' do
    entered = create(:pipeline_stage, pipeline: deal.pipeline, position: 5)
    rule.update!(event_name: 'deal_stage_changed',
                 conditions: [{ 'attribute_key' => 'pipeline_stage_id', 'filter_operator' => 'equal_to', 'values' => [entered.id.to_s] }])
    stage_change = build(:deal_stage_change, account: account, deal: deal, from_stage: deal.pipeline_stage, to_stage: entered)

    listener.deal_stage_changed(Events::Base.new('deal_stage_changed', Time.zone.now, deal: deal, deal_stage_change: stage_change))

    expect(AutomationRules::DealActionService).to have_received(:new).with(rule, deal)
  end
end
