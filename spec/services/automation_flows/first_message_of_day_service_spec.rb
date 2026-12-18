require 'rails_helper'

RSpec.describe AutomationFlows::FirstMessageOfDayService do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:contact) { create(:contact, account: account) }
  let(:contact_inbox) { create(:contact_inbox, contact: contact, inbox: inbox) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact, contact_inbox: contact_inbox) }

  # Midday, so "2 hours ago" and "yesterday" never cross the day boundary
  # whatever hour the suite runs at.
  around { |example| travel_to(Time.zone.local(2026, 12, 17, 12)) { example.run } }

  before { account.enable_features!('crm_pipeline') }

  def incoming_message(content: 'oi', created_at: Time.current, conversation: self.conversation)
    create(:message, account: account, inbox: inbox, conversation: conversation,
                     message_type: :incoming, content: content, sender: contact, created_at: created_at)
  end

  it 'starts a first_message_of_day flow on the contact first message of the day' do
    flow = create(:automation_flow, account: account, event_name: 'first_message_of_day',
                                    steps_attributes: [{ kind: 'message', payload: { 'content' => 'Bom dia!', 'content_type' => 'text' } }])
    message = incoming_message

    expect do
      described_class.new(account: account, message: message).perform
    end.to change { flow.runs.count }.by(1)
  end

  it 'does not start the flow when the contact already wrote earlier the same day' do
    flow = create(:automation_flow, account: account, event_name: 'first_message_of_day')
    incoming_message(created_at: 2.hours.ago)
    message = incoming_message

    expect do
      described_class.new(account: account, message: message).perform
    end.not_to(change { flow.runs.count })
  end

  it 'ignores outgoing messages' do
    flow = create(:automation_flow, account: account, event_name: 'first_message_of_day')
    message = create(:message, account: account, inbox: inbox, conversation: conversation,
                               message_type: :outgoing, content: 'hi', sender: nil)

    expect do
      described_class.new(account: account, message: message).perform
    end.not_to(change { flow.runs.count })
  end

  it 'counts a message from another day as first of today' do
    flow = create(:automation_flow, account: account, event_name: 'first_message_of_day')
    incoming_message(created_at: 2.days.ago)
    message = incoming_message

    expect do
      described_class.new(account: account, message: message).perform
    end.to change { flow.runs.count }.by(1)
  end
end
