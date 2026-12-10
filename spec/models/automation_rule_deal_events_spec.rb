require 'rails_helper'

RSpec.describe AutomationRule do
  let(:account) { create(:account) }
  let(:deal_conditions) { [{ 'attribute_key' => 'pipeline_id', 'filter_operator' => 'equal_to', 'values' => [1], 'query_operator' => nil }] }
  let(:deal_actions) { [{ 'action_name' => 'create_task', 'action_params' => ['Ligar para o paciente'] }] }

  def deal_rule(**attrs)
    build(:automation_rule, account: account, event_name: 'deal_stage_changed', conditions: deal_conditions,
                            actions: deal_actions, **attrs)
  end

  context 'with the CRM pipeline feature' do
    before { account.enable_features!('crm_pipeline') }

    it 'accepts deal conditions and actions' do
      expect(deal_rule).to be_valid
    end

    it 'rejects conversation-only conditions and actions' do
      rule = deal_rule(conditions: [{ 'attribute_key' => 'inbox_id', 'filter_operator' => 'equal_to', 'values' => [1] }],
                       actions: [{ 'action_name' => 'resolve_conversation', 'action_params' => [] }])

      expect(rule).not_to be_valid
      expect(rule.errors.attribute_names).to include(:conditions, :actions)
    end

    it 'rejects a delay' do
      expect(deal_rule(execution_delay: 60)).not_to be_valid
    end
  end

  it 'needs the CRM pipeline feature to create a deal rule' do
    rule = deal_rule

    expect(rule).not_to be_valid
    expect(rule.errors[:event_name]).to be_present
  end

  it 'lets conversation rules create deals and tasks' do
    rule = build(:automation_rule, account: account, event_name: 'conversation_created',
                                   actions: [{ 'action_name' => 'create_deal', 'action_params' => [1] },
                                             { 'action_name' => 'create_task', 'action_params' => ['Retornar'] }])

    expect(rule).to be_valid
  end
end
