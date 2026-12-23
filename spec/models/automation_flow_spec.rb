require 'rails_helper'

RSpec.describe AutomationFlow do
  let(:account) { create(:account) }

  describe 'validations' do
    it 'requires a supported event name' do
      flow = build(:automation_flow, account: account, event_name: 'nope')
      expect(flow).not_to be_valid
      expect(flow.errors[:event_name]).to be_present
    end

    it 'requires the CRM pipeline feature for a deal event' do
      account.disable_features!('crm_pipeline')
      expect(build(:automation_flow, account: account, event_name: 'deal_created')).not_to be_valid
    end

    it 'accepts a deal event when the pipeline feature is on' do
      account.enable_features!('crm_pipeline')
      expect(build(:automation_flow, account: account, event_name: 'deal_created')).to be_valid
    end

    it 'accepts a conversation event without the pipeline feature' do
      expect(build(:automation_flow, account: account, event_name: 'conversation_created')).to be_valid
    end

    it 'accepts the first_message_of_day trigger' do
      expect(build(:automation_flow, account: account, event_name: 'first_message_of_day')).to be_valid
    end

    it 'rejects a malformed activation window' do
      flow = build(:automation_flow, account: account, event_name: 'conversation_created',
                                     active_hours: { 'enabled' => true, 'start' => '25:00' })
      expect(flow).not_to be_valid
      expect(flow.errors[:active_hours]).to be_present
    end

    it 'accepts a well-formed activation window' do
      flow = build(:automation_flow, account: account, event_name: 'conversation_created',
                                     active_hours: { 'enabled' => true, 'days' => [1, 2, 3], 'start' => '09:00', 'end' => '18:00' })
      expect(flow).to be_valid
    end
  end

  describe '#within_active_hours?' do
    it 'is always active when the flow has no window' do
      flow = build(:automation_flow, account: account, event_name: 'conversation_created', active_hours: nil)
      expect(flow.within_active_hours?(Time.zone.parse('2030-01-01 03:00'))).to be(true)
    end

    it 'is active inside the window and inactive outside it' do
      account.update!(reporting_timezone: 'UTC')
      flow = build(:automation_flow, account: account, event_name: 'conversation_created',
                                     active_hours: { 'enabled' => true, 'days' => [1], 'start' => '09:00', 'end' => '18:00' })
      monday_inside = Time.find_zone!('UTC').parse('2030-01-07 10:00') # 2030-01-07 is a Monday
      monday_outside = Time.find_zone!('UTC').parse('2030-01-07 20:00')

      expect(flow.within_active_hours?(monday_inside)).to be(true)
      expect(flow.within_active_hours?(monday_outside)).to be(false)
    end

    it 'is inactive on a day not in the window' do
      account.update!(reporting_timezone: 'UTC')
      flow = build(:automation_flow, account: account, event_name: 'conversation_created',
                                     active_hours: { 'enabled' => true, 'days' => [1], 'start' => '09:00', 'end' => '18:00' })
      tuesday = Time.find_zone!('UTC').parse('2030-01-08 10:00')

      expect(flow.within_active_hours?(tuesday)).to be(false)
    end
  end

  describe '#ordered_steps=' do
    it 'renumbers steps by the sent order, overriding client positions' do
      account.enable_features!('crm_pipeline')
      flow = create(:automation_flow, account: account, event_name: 'deal_created')
      flow.ordered_steps = [
        { kind: 'action', payload: { 'action_name' => 'create_task', 'action_params' => ['A'] }, position: 9 },
        { kind: 'wait', payload: { 'minutes' => 30 }, position: 2 }
      ]
      flow.save!

      expect(flow.steps.order(:position).map(&:position)).to eq([0, 1])
      expect(flow.steps.order(:position).map(&:kind)).to eq(%w[action wait])
    end

    it 'replaces existing steps on a second write' do
      account.enable_features!('crm_pipeline')
      flow = create(:automation_flow, account: account, event_name: 'deal_created')
      flow.ordered_steps = [{ kind: 'action', payload: { 'action_name' => 'create_task', 'action_params' => ['A'] } }]
      flow.save!
      flow.ordered_steps = [{ kind: 'action', payload: { 'action_name' => 'create_task', 'action_params' => ['B'] } }]
      flow.save!

      expect(flow.steps.reload.pluck(Arel.sql("payload->>'action_name'"))).to eq(['create_task'])
      expect(flow.steps.count).to eq(1)
    end

    it 'refuses a jump to a step that does not exist' do
      flow = create(:automation_flow, account: account, event_name: 'conversation_created')
      flow.ordered_steps = [
        { kind: 'message', payload: { 'content' => 'Oi', 'content_type' => 'text', 'label' => 'inicio' } },
        { kind: 'wait', payload: { 'minutes' => 10 } },
        { kind: 'goto', payload: { 'label' => 'fim' } }
      ]

      expect(flow).not_to be_valid
      expect(flow.errors[:steps].join).to include('fim')
    end

    it 'accepts a jump to a named step' do
      flow = create(:automation_flow, account: account, event_name: 'conversation_created')
      flow.ordered_steps = [
        { kind: 'message', payload: { 'content' => 'Oi', 'content_type' => 'text', 'label' => 'inicio' } },
        { kind: 'wait', payload: { 'minutes' => 10 } },
        { kind: 'goto', payload: { 'label' => 'inicio' } }
      ]

      expect(flow).to be_valid
    end

    it 'still saves other changes to a flow written before the jump check' do
      flow = create(:automation_flow, account: account, event_name: 'conversation_created',
                                      steps_attributes: [{ kind: 'end', payload: {} }])
      flow.steps.first.update!(kind: 'goto', payload: { 'label' => 'sumiu' })

      expect(flow.reload.update(active: false)).to be(true)
    end
  end

  describe '#applies_to_inbox?' do
    let(:inbox) { create(:inbox, account: account) }
    let(:other_inbox) { create(:inbox, account: account) }

    it 'applies to every inbox when the flow has no binding' do
      flow = create(:automation_flow, account: account, event_name: 'conversation_created')
      expect(flow.applies_to_inbox?(inbox.id)).to be(true)
      expect(flow.applies_to_inbox?(other_inbox.id)).to be(true)
    end

    it 'only applies to the bound inboxes' do
      flow = create(:automation_flow, account: account, event_name: 'conversation_created', inbox_ids: [inbox.id])
      expect(flow.applies_to_inbox?(inbox.id)).to be(true)
      expect(flow.applies_to_inbox?(other_inbox.id)).to be(false)
    end

    it 'does not apply a bound flow when the subject has no inbox' do
      flow = create(:automation_flow, account: account, event_name: 'conversation_created', inbox_ids: [inbox.id])
      expect(flow.applies_to_inbox?(nil)).to be(false)
    end
  end

  describe '#inbox_ids=' do
    it 'replaces the binding whole and clears it with an empty list' do
      inbox = create(:inbox, account: account)
      flow = create(:automation_flow, account: account, event_name: 'conversation_created', inbox_ids: [inbox.id])
      expect(flow.reload.inboxes.pluck(:id)).to eq([inbox.id])

      flow.update!(inbox_ids: [])
      expect(flow.reload.inboxes).to be_empty
    end

    it 'removes the bindings when the flow is destroyed' do
      inbox = create(:inbox, account: account)
      flow = create(:automation_flow, account: account, event_name: 'conversation_created', inbox_ids: [inbox.id])

      expect { flow.destroy! }.to change(AutomationFlowInbox, :count).by(-1)
    end
  end
end
