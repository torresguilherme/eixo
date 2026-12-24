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
  let(:conversation) { create(:conversation, account: account, inbox: inbox) }

  def sent_message
    message = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :outgoing)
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
