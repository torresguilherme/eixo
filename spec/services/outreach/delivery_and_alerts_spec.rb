require 'rails_helper'

RSpec.describe 'WhatsApp delivery monitoring' do # rubocop:disable RSpec/DescribeClass
  include ActiveJob::TestHelper

  let(:account) { create(:account) }
  let!(:channel) do
    create(:channel_whatsapp, account: account, provider: 'evolution', phone_number: '+5511900000002', sync_templates: false,
                              validate_provider_config: false,
                              provider_config: { 'api_url' => 'http://evolution.test', 'api_key' => 'k', 'instance_name' => 'two',
                                                 'connection_state' => 'open' })
  end
  let(:inbox) { channel.inbox }
  let(:policy) { InboxOutreachPolicy.for(inbox) }

  def sent_message(to: create(:conversation, account: account, inbox: inbox))
    message = create(:message, account: account, inbox: inbox, conversation: to, message_type: :outgoing)
    Outreach::MessageGate.new(message: message).pass?
    message
  end

  def fail_with(message, error = 'boom')
    Messages::StatusUpdateService.new(message, 'failed', error).perform
  end

  it 'pauses after repeated failures and tells the administrators once' do
    create(:user, account: account, role: :administrator)
    policy.update!(failure_pause_threshold: 2)

    expect { 3.times { fail_with(sent_message) } }
      .to have_enqueued_mail(AdministratorNotifications::ChannelNotificationsMailer, :whatsapp_attention).once
    expect(policy.reload).to have_attributes(paused?: true, pause_reason: 'failures')
  end

  it 'starts counting again after a delivery' do
    fail_with(sent_message)
    expect { sent_message.update!(source_id: 'ABC') }.to change { policy.reload.consecutive_failures }.from(1).to(0)
  end

  it 'does not count the same customer failing again for an unexplained reason, nor pause the channel for it' do
    conversation = create(:conversation, account: account, inbox: inbox)
    6.times { fail_with(sent_message(to: conversation)) }

    expect(policy.reload).to have_attributes(consecutive_failures: 1, paused?: false)
  end

  it 'counts a broken credential even with one customer, and says what happened' do
    conversation = create(:conversation, account: account, inbox: inbox)
    5.times { fail_with(sent_message(to: conversation), '190: Access token has expired') }

    expect(policy.reload).to have_attributes(paused?: true, last_failure_kind: 'credential')
  end

  it 'keeps counting when every message is accepted and refused later' do
    policy.update!(failure_pause_threshold: 3)
    3.times do |index|
      message = sent_message
      message.update!(source_id: "WA#{index}")
      fail_with(message, '131000: Something went wrong')
    end

    expect(policy.reload).to be_paused
  end

  it 'starts counting again when a message arrives between failures' do
    4.times { fail_with(sent_message, '131000: Something went wrong') }
    good = sent_message
    good.update!(source_id: 'WA')
    Messages::StatusUpdateService.new(good, 'delivered').perform
    fail_with(sent_message, '131000: Something went wrong')

    expect(policy.reload).to have_attributes(consecutive_failures: 1, paused?: false)
  end

  it 'pauses at once when the platform announces a restriction' do
    fail_with(sent_message, '368: Temporarily blocked for policies violations')

    expect(policy.reload).to have_attributes(paused?: true, pause_reason: 'restricted')
  end

  it 'counts a repeated failure webhook once' do
    message = sent_message
    3.times { fail_with(message, '190: Access token has expired') }

    expect(policy.reload.consecutive_failures).to eq(1)
  end

  it 'counts one more attempt of the same message without a second dispatch' do
    message = sent_message
    fail_with(message)
    Messages::StatusUpdateService.new(message, 'sent').perform
    Outreach::MessageGate.new(message: message).pass?

    expect(OutreachDispatch.where(message_id: message.id).sole).to have_attributes(status: 'attempted', attempts: 2)
  end

  it 'keeps the count and the pause after the server restarts' do
    5.times { fail_with(sent_message, '131000: Something went wrong') }

    expect(InboxOutreachPolicy.find(policy.id)).to have_attributes(paused?: true, consecutive_failures: 5)
    message = create(:message, account: account, inbox: inbox, message_type: :outgoing,
                               conversation: create(:conversation, account: account, inbox: inbox))
    expect(Outreach::MessageGate.new(message: message).pass?).to be false
  end

  it 'does not replace a manual pause, and starts from zero when a person resumes' do
    messages = Array.new(5) { sent_message }
    policy.pause!('manual')
    messages.each { |message| fail_with(message, '131000: Something went wrong') }
    expect(policy.reload.pause_reason).to eq('manual')

    policy.resume!
    expect(policy).to have_attributes(paused?: false, consecutive_failures: 0, failed_contact_ids: [])
  end

  it 'stays paused when the e-mail server is down' do
    create(:user, account: account, role: :administrator)
    allow_any_instance_of(Mail::Message).to receive(:deliver).and_raise(Errno::ECONNREFUSED) # rubocop:disable RSpec/AnyInstance
    begin
      perform_enqueued_jobs(only: ActionMailer::MailDeliveryJob) { 5.times { fail_with(sent_message, '131000: Something went wrong') } }
    rescue Errno::ECONNREFUSED
      nil
    end

    expect(policy.reload).to be_paused
  end

  it 'tells delivered from accepted in the counts of the day' do
    sent_message.update!(source_id: 'A')
    delivered = sent_message
    delivered.update!(source_id: 'B')
    2.times { Messages::StatusUpdateService.new(delivered, 'delivered').perform }
    fail_with(sent_message)
    sent_message

    expect(Outreach::Overview.new(inbox).as_json[:today]).to include(attempted: 4, sent: 2, delivered: 1, failed: 1, pending: 1, held: 0)
  end

  it 'does not count what the gate held or what is a rule about the customer' do
    fail_with(sent_message, '131047: Re-engagement message')
    policy.pause!('manual')
    sent_message

    expect(policy.reload.consecutive_failures).to eq(0)
  end

  it 'fails the message instead of sending twice when the server does not answer' do
    stub_request(:post, 'http://evolution.test/message/sendText/two').to_timeout
    message = sent_message

    expect { SendReplyJob.perform_now(message.id) }.not_to raise_error
    expect(message.reload).to be_failed
    expect(message.external_error).to be_present
  end

  describe 'connection events' do
    def event(state, reason = nil)
      Webhooks::EvolutionEventsJob.new.perform(instance_name: 'two', event: 'connection.update', data: { state: state, statusReason: reason })
      channel.reload
    end

    it 'waits before alerting about a drop and says nothing if it came back' do
      expect { event('close', 408) }.to have_enqueued_job(Outreach::ConnectionAlertJob).at(a_value > 4.minutes.from_now)
      stub_request(:get, %r{http://evolution.test/instance/fetchInstances}).to_return(status: 500)
      event('open')

      expect { Outreach::ConnectionAlertJob.perform_now(channel) }.not_to have_enqueued_mail
    end

    it 'pauses and alerts when WhatsApp denies the access' do
      perform_enqueued_jobs(only: Outreach::ConnectionAlertJob) { event('close', 403) }

      expect(Outreach::ConnectionStatus.new(channel.inbox).state).to eq('restricted')
      expect(policy.reload.pause_reason).to eq('restricted')
    end

    it 'does not alert twice for the same event' do
      event('close', 401)
      expect { event('close', 401) }.not_to have_enqueued_job(Outreach::ConnectionAlertJob)
    end

    it 'marks a message the platform refused' do
      message = sent_message
      message.update!(source_id: 'WA1')
      Webhooks::EvolutionEventsJob.new.perform(instance_name: 'two', event: 'messages.update', data: { keyId: 'WA1', status: 'ERROR' })

      expect(message.reload).to be_failed
    end
  end
end
