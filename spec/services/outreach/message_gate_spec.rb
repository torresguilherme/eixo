require 'rails_helper'

RSpec.describe Outreach::MessageGate do
  let(:account) { create(:account, locale: 'pt_BR') }
  let(:channel) do
    create(:channel_whatsapp, account: account, provider: 'evolution', phone_number: '+5511900000001', sync_templates: false,
                              validate_provider_config: false,
                              provider_config: { 'api_url' => 'http://evolution.test', 'api_key' => 'k', 'instance_name' => 'one',
                                                 'connection_state' => 'open' })
  end
  let(:inbox) { channel.inbox }
  let(:policy) { InboxOutreachPolicy.for(inbox) }
  let(:agent) { create(:user, account: account) }

  def new_contact
    contact = create(:contact, account: account)
    create(:conversation, account: account, inbox: inbox, contact: contact)
  end

  def outgoing(conversation, sender: nil, **attributes)
    traits = sender ? [] : [:bot_message]
    create(:message, *traits, account: account, inbox: conversation.inbox, conversation: conversation, message_type: :outgoing,
                              sender: sender, **attributes)
  end

  def incoming(conversation, content = 'oi', **attributes)
    create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming, sender: conversation.contact,
                     content: content, **attributes)
  end

  def pass?(message)
    described_class.new(message: message).pass?
  end

  it 'lets everything through by default and records what is proactive and new' do
    message = outgoing(new_contact)

    expect(pass?(message)).to be true
    expect(OutreachDispatch.find_by(message_id: message.id)).to have_attributes(proactive: true, new_contact: true, account_id: account.id)
  end

  it 'counts a message once when the job runs again' do
    message = outgoing(new_contact)

    expect { 2.times { pass?(message) } }.to change(OutreachDispatch, :count).by(1)
  end

  describe 'pause' do
    before { policy.pause!('manual') }

    it 'holds automatic messages with the reason, and still lets a person answer the customer' do
      conversation = new_contact
      incoming(conversation)
      automatic = outgoing(conversation)

      expect(pass?(automatic)).to be false
      expect(automatic.reload).to have_attributes(status: 'failed', external_error: a_string_including('pausados'))
      expect(pass?(outgoing(conversation, sender: agent))).to be true
    end

    it 'holds a person starting a conversation' do
      expect(pass?(outgoing(new_contact, sender: agent))).to be false
    end

    it 'does not reach the inbox of another company' do
      other = create(:channel_whatsapp, provider: 'evolution', phone_number: '+5511900000009', sync_templates: false,
                                        validate_provider_config: false, provider_config: { 'connection_state' => 'open' })
      message = create(:message, :bot_message, account: other.account, inbox: other.inbox,
                                               conversation: create(:conversation, account: other.account, inbox: other.inbox))

      expect(pass?(message)).to be true
    end
  end

  it 'holds automatic messages while the session is down' do
    channel.record_connection_state!('close', reason: 401)
    conversation = new_contact
    incoming(conversation)

    expect(pass?(outgoing(conversation))).to be false
    expect(pass?(outgoing(conversation, sender: agent))).to be true
  end

  describe 'limits' do
    it 'stops company-started messages at the daily limit and keeps answering' do
      policy.update!(daily_proactive_limit: 1)
      talking = new_contact
      incoming(talking)

      expect(pass?(outgoing(new_contact))).to be true
      expect(pass?(outgoing(new_contact))).to be false
      expect(pass?(outgoing(talking))).to be true
    end

    it 'limits new contacts apart from the ones already known' do
      policy.update!(daily_new_contact_limit: 1)
      known = new_contact
      pass?(outgoing(known))

      expect(pass?(outgoing(new_contact))).to be false
      expect(pass?(outgoing(known))).to be true
    end

    it 'starts again on the next day' do
      policy.update!(daily_proactive_limit: 1)
      travel_to(1.day.ago) { pass?(outgoing(new_contact)) }

      expect(pass?(outgoing(new_contact))).to be true
    end
  end

  it 'keeps company-started messages inside the chosen hours of the account time zone' do
    account.update!(reporting_timezone: 'America/Sao_Paulo')
    policy.update!(hours_enabled: true, hours_start: '09:00', hours_end: '18:00', hours_days: [1, 2, 3, 4, 5])

    travel_to(Time.utc(2026, 12, 22, 23, 0)) { expect(pass?(outgoing(new_contact))).to be false }
    travel_to(Time.utc(2026, 12, 22, 15, 0)) { expect(pass?(outgoing(new_contact))).to be true }
  end

  describe 'consent' do
    def record(contact, decision)
      Contacts::ConsentRecorder.new(contact, decision: decision, source: 'conversation').perform
    end

    it 'silences automations after an opt-out until the customer writes again, without a new marketing consent' do
      conversation = new_contact
      travel_to(10.minutes.ago) { incoming(conversation, 'SAIR') }
      expect(pass?(outgoing(conversation))).to be false

      incoming(conversation, 'Qual o horário de vocês?')
      expect(pass?(outgoing(conversation))).to be true
      expect(conversation.contact.reload.communication_preference).to be_marketing_revoked
    end

    it 'treats a campaign as proactive even while the customer is talking' do
      conversation = new_contact
      record(conversation.contact, 'revoked')
      incoming(conversation)

      expect(pass?(outgoing(conversation, additional_attributes: { campaign_id: 1 }))).to be false
    end

    it 'treats a deal automation as proactive even while the customer is talking' do
      account.enable_features!(:crm_pipeline)
      rule = create(:automation_rule, account: account, event_name: 'deal_won', conditions: [],
                                      actions: [{ action_name: 'send_message', action_params: ['oi'] }])
      conversation = new_contact
      record(conversation.contact, 'revoked')
      incoming(conversation)

      expect(pass?(outgoing(conversation, content_attributes: { automation_rule_id: rule.id }))).to be false
    end

    it 'treats an integration that uses a person token as automatic' do
      conversation = new_contact
      record(conversation.contact, 'revoked')

      expect(pass?(outgoing(conversation, sender: agent, additional_attributes: { via_api: true }))).to be false
      expect(pass?(outgoing(conversation, sender: agent))).to be true
    end

    it 'nobody starts a conversation with someone on the do-not-contact list, but an answer goes out' do
      conversation = new_contact
      record(conversation.contact, 'blocked')
      expect(pass?(outgoing(conversation, sender: agent))).to be false

      incoming(conversation)
      expect(pass?(outgoing(conversation, sender: agent))).to be true
    end

    it 'demands a recorded consent when the channel asks for it' do
      policy.update!(require_consent: true)
      conversation = new_contact
      expect(pass?(outgoing(conversation))).to be false

      record(conversation.contact, 'granted')
      expect(pass?(outgoing(conversation))).to be true
    end

    it 'holds for channels that are not WhatsApp too' do
      api_inbox = create(:inbox, account: account, channel: create(:channel_api, account: account))
      conversation = create(:conversation, account: account, inbox: api_inbox)
      record(conversation.contact, 'revoked')

      expect(pass?(outgoing(conversation))).to be false
    end
  end

  it 'is the door of SendReplyJob' do
    policy.pause!('manual')
    message = outgoing(new_contact)
    expect(Whatsapp::SendOnWhatsappService).not_to receive(:new)

    SendReplyJob.perform_now(message.id)

    expect(message.reload).to be_failed
  end
end
