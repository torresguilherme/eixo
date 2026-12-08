require 'rails_helper'

RSpec.describe AutomationFlows::TriggerService do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline) }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }

  before { account.enable_features!('crm_pipeline') }

  def run_for(**extra)
    described_class.new(account: account, event_name: 'deal_created', deal: deal, **extra).perform
  end

  it 'runs an active flow matching the event' do
    flow = create(:automation_flow, account: account, event_name: 'deal_created',
                                    steps_attributes: [{ kind: 'action', payload: { 'action_name' => 'create_task', 'action_params' => ['Hi'] } }])

    run_for

    expect(flow.runs.reload.first).to be_completed
    expect(deal.tasks.pluck(:title)).to eq(['Hi'])
  end

  it 'ignores flows for another event' do
    flow = create(:automation_flow, account: account, event_name: 'deal_closed',
                                    steps_attributes: [{ kind: 'action', payload: { 'action_name' => 'create_task', 'action_params' => ['Hi'] } }])

    run_for

    expect(flow.runs.count).to eq(0)
  end

  it 'ignores inactive flows' do
    flow = create(:automation_flow, account: account, event_name: 'deal_created', active: false,
                                    steps_attributes: [{ kind: 'action', payload: { 'action_name' => 'create_task', 'action_params' => ['Hi'] } }])

    run_for

    expect(flow.runs.count).to eq(0)
  end

  it 'does not start a flow whose conditions do not match the deal' do
    flow = create(:automation_flow, account: account, event_name: 'deal_created',
                                    conditions: [{ 'attribute_key' => 'deal_value', 'filter_operator' => 'is_greater_than',
                                                   'values' => ['999999'], 'query_operator' => nil }],
                                    steps_attributes: [{ kind: 'action', payload: { 'action_name' => 'create_task', 'action_params' => ['Hi'] } }])

    run_for

    expect(flow.runs.count).to eq(0)
  end

  it 'does not start a flow outside its activation window' do
    account.update!(reporting_timezone: 'UTC')
    flow = create(:automation_flow, account: account, event_name: 'deal_created',
                                    active_hours: { 'enabled' => true, 'days' => [0, 1, 2, 3, 4, 5, 6],
                                                    'start' => '00:00', 'end' => '00:01' },
                                    steps_attributes: [{ kind: 'action', payload: { 'action_name' => 'create_task', 'action_params' => ['Hi'] } }])

    travel_to Time.find_zone!('UTC').parse('2030-01-07 12:00') do
      run_for
    end

    expect(flow.runs.count).to eq(0)
  end

  describe 'channel binding' do
    let(:inbox) { create(:inbox, account: account) }
    let(:other_inbox) { create(:inbox, account: account) }
    let(:contact) { create(:contact, account: account) }

    def run_conversation_for(conversation, **extra)
      described_class.new(account: account, event_name: 'conversation_created', conversation: conversation, **extra).perform
    end

    it 'runs an unbound flow on any inbox' do
      flow = create(:automation_flow, account: account, event_name: 'conversation_created')
      conversation = create(:conversation, account: account, inbox: other_inbox, contact: contact)

      run_conversation_for(conversation)

      expect(flow.runs.count).to eq(1)
    end

    it 'only runs a bound flow on its inboxes' do
      flow = create(:automation_flow, account: account, event_name: 'conversation_created', inbox_ids: [inbox.id])
      on_binding = create(:conversation, account: account, inbox: inbox, contact: contact)
      off_binding = create(:conversation, account: account, inbox: other_inbox, contact: contact)

      run_conversation_for(off_binding)
      expect(flow.runs.count).to eq(0)

      run_conversation_for(on_binding)
      expect(flow.runs.count).to eq(1)
    end

    it 'does not run a bound flow on a deal with no conversation' do
      flow = create(:automation_flow, account: account, event_name: 'deal_created', inbox_ids: [inbox.id])

      run_for

      expect(flow.runs.count).to eq(0)
    end

    it 'runs a deal-bound flow when the deal has a conversation on that inbox' do
      flow = create(:automation_flow, account: account, event_name: 'deal_created', inbox_ids: [inbox.id])
      create(:deal_conversation, deal: deal, conversation: create(:conversation, account: account, inbox: inbox, contact: contact))

      run_for

      expect(flow.runs.count).to eq(1)
    end
  end
end
