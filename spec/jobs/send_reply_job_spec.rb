require 'rails_helper'

RSpec.describe SendReplyJob do
  subject(:job) { described_class.perform_later(message) }

  let(:message) { create(:message) }

  it 'enqueues the job' do
    expect { job }.to have_enqueued_job(described_class)
      .with(message)
      .on_queue('high')
  end

  context 'when the job is triggered on a new message' do
    let(:process_service) { double }

    before do
      allow(process_service).to receive(:perform)
    end

    def expect_mapped_service_to_perform(message, service_class_name)
      channel_name = message.conversation.inbox.channel.class.name
      service_class = described_class::CHANNEL_SERVICES.fetch(channel_name)

      expect(service_class.name).to eq(service_class_name)
      expect(service_class).to receive(:new).with(message: message).and_return(process_service)
      expect(process_service).to receive(:perform)

      described_class.perform_now(message.id)
    end

    it 'calls Facebook::SendOnFacebookService when its facebook message' do
      stub_request(:post, /graph.facebook.com/)
      facebook_channel = create(:channel_facebook_page)
      facebook_inbox = create(:inbox, channel: facebook_channel)
      message = create(:message, conversation: create(:conversation, inbox: facebook_inbox))
      allow(Facebook::SendOnFacebookService).to receive(:new).with(message: message).and_return(process_service)
      expect(Facebook::SendOnFacebookService).to receive(:new).with(message: message)
      expect(process_service).to receive(:perform)
      described_class.perform_now(message.id)
    end

    it 'calls ::Twitter::SendOnTwitterService when its twitter message' do
      twitter_channel = create(:channel_twitter_profile)
      twitter_inbox = create(:inbox, channel: twitter_channel)
      message = create(:message, conversation: create(:conversation, inbox: twitter_inbox))
      expect_mapped_service_to_perform(message, 'Twitter::SendOnTwitterService')
    end

    it 'calls ::Twilio::SendOnTwilioService when its twilio message' do
      twilio_channel = create(:channel_twilio_sms)
      message = create(:message, conversation: create(:conversation, inbox: twilio_channel.inbox))
      expect_mapped_service_to_perform(message, 'Twilio::SendOnTwilioService')
    end

    it 'calls ::Telegram::SendOnTelegramService when its telegram message' do
      telegram_channel = create(:channel_telegram)
      message = create(:message, conversation: create(:conversation, inbox: telegram_channel.inbox))
      expect_mapped_service_to_perform(message, 'Telegram::SendOnTelegramService')
    end

    it 'calls ::Line:SendOnLineService when its line message' do
      line_channel = create(:channel_line)
      message = create(:message, conversation: create(:conversation, inbox: line_channel.inbox))
      expect_mapped_service_to_perform(message, 'Line::SendOnLineService')
    end

    it 'calls ::Whatsapp:SendOnWhatsappService when its whatsapp message' do
      stub_request(:post, 'https://waba.360dialog.io/v1/configs/webhook')
      whatsapp_channel = create(:channel_whatsapp, sync_templates: false)
      message = create(:message, conversation: create(:conversation, inbox: whatsapp_channel.inbox))
      expect_mapped_service_to_perform(message, 'Whatsapp::SendOnWhatsappService')
    end

    it 'calls ::Sms::SendOnSmsService when its sms message' do
      sms_channel = create(:channel_sms)
      message = create(:message, conversation: create(:conversation, inbox: sms_channel.inbox))
      expect_mapped_service_to_perform(message, 'Sms::SendOnSmsService')
    end

    it 'calls ::Instagram::Direct::SendOnInstagramService when its instagram message' do
      instagram_channel = create(:channel_instagram)
      message = create(:message, conversation: create(:conversation, inbox: instagram_channel.inbox))
      expect_mapped_service_to_perform(message, 'Instagram::SendOnInstagramService')
    end

    it 'calls ::Instagram::Messenger::SendOnInstagramService when its an instagram_direct_message from facebook channel' do
      stub_request(:post, /graph.facebook.com/)
      facebook_channel = create(:channel_facebook_page)
      facebook_inbox = create(:inbox, channel: facebook_channel)
      conversation = create(:conversation,
                            inbox: facebook_inbox,
                            additional_attributes: { 'type' => 'instagram_direct_message' })
      message = create(:message, conversation: conversation)

      allow(Instagram::Messenger::SendOnInstagramService).to receive(:new).with(message: message).and_return(process_service)
      expect(Instagram::Messenger::SendOnInstagramService).to receive(:new).with(message: message)
      expect(process_service).to receive(:perform)
      described_class.perform_now(message.id)
    end

    it 'calls ::Email::SendOnEmailService when its email message' do
      email_channel = create(:channel_email)
      message = create(:message, conversation: create(:conversation, inbox: email_channel.inbox))
      expect_mapped_service_to_perform(message, 'Email::SendOnEmailService')
    end

    it 'calls ::Messages::SendEmailNotificationService when its webwidget message' do
      webwidget_channel = create(:channel_widget)
      message = create(:message, conversation: create(:conversation, inbox: webwidget_channel.inbox))
      expect_mapped_service_to_perform(message, 'Messages::SendEmailNotificationService')
    end

    it 'calls ::Messages::SendEmailNotificationService when its api channel message' do
      api_channel = create(:channel_api)
      message = create(:message, conversation: create(:conversation, inbox: api_channel.inbox))
      expect_mapped_service_to_perform(message, 'Messages::SendEmailNotificationService')
    end

    it 'calls ::Tiktok::SendOnTiktokService when its tiktok message' do
      tiktok_channel = create(:channel_tiktok)
      message = create(:message, conversation: create(:conversation, inbox: tiktok_channel.inbox))
      expect_mapped_service_to_perform(message, 'Tiktok::SendOnTiktokService')
    end
  end

  describe 'proposal links' do
    let(:account) { create(:account) }
    let(:contact) { create(:contact, account: account) }
    let(:channel) { create(:channel_api, account: account, webhook_url: nil) }
    let(:conversation) { create(:conversation, account: account, inbox: channel.inbox, contact: contact) }
    let(:proposal) { create(:proposal, account: account, contact: contact) }
    let(:link) { "https://app.example.com#{proposal.public_path}" }
    let(:message) do
      create(:message, account: account, conversation: conversation, message_type: :outgoing, content: "Here is your proposal: #{link}")
    end

    before { account.enable_features!('proposals') }

    around do |example|
      with_modified_env(FRONTEND_URL: 'https://app.example.com') { example.run }
    end

    it 'records the send only after the outgoing reply is dispatched and keeps its first timestamp' do
      message
      expect(proposal.reload).to be_draft

      described_class.perform_now(message.id)
      expect(proposal.reload).to be_sent
      sent_at = proposal.sent_at

      travel 1.minute do
        described_class.perform_now(message.id)
        expect(proposal.reload.sent_at).to eq(sent_at)
      end
    end

    it 'keeps a private note with the link from counting as a send' do
      message.update!(private: true)

      described_class.perform_now(message.id)

      expect(proposal.reload).to be_draft
    end

    it 'keeps a draft when the sender removes the link from the reply' do
      message.update!(content: 'Here is more information.')

      described_class.perform_now(message.id)

      expect(proposal.reload).to be_draft
    end

    it 'keeps a draft for a proposal belonging to another contact' do
      proposal.update!(contact: create(:contact, account: account))

      described_class.perform_now(message.id)

      expect(proposal.reload).to be_draft
    end

    it 'keeps a proposal from another account in draft' do
      other_proposal = create(:proposal)
      message.update!(content: "https://app.example.com#{other_proposal.public_path}")

      described_class.perform_now(message.id)

      expect(other_proposal.reload).to be_draft
    end

    context 'when the API inbox has an external connector' do
      let(:channel) { create(:channel_api, account: account, webhook_url: 'https://connector.example.com/hook') }

      it 'waits for a delivery update and handles a failed attempt followed by a retry' do
        described_class.perform_now(message.id)
        expect(proposal.reload).to be_draft

        Messages::StatusUpdateService.new(message, 'failed', 'Rejected by the test connector').perform
        expect(proposal.reload).to be_draft

        Messages::StatusUpdateService.new(message, 'sent').perform
        expect(proposal.reload).to be_draft

        Messages::StatusUpdateService.new(message, 'delivered').perform
        expect(proposal.reload).to be_sent
      end
    end

    context 'when the proposal was accepted before delivery confirmation' do
      let(:proposal) { create(:proposal, account: account, contact: contact, status: :accepted) }

      it 'preserves the decision' do
        described_class.perform_now(message.id)

        expect(proposal.reload).to be_accepted
      end
    end
  end

  describe 'a WhatsApp provider that does not answer' do
    include ActiveJob::TestHelper

    let(:channel) { create(:channel_whatsapp, provider: 'whatsapp_cloud', sync_templates: false, validate_provider_config: false) }
    let(:conversation) { create(:conversation, inbox: channel.inbox, account: channel.account) }
    let(:message) { create(:message, message_type: :outgoing, conversation: conversation, inbox: channel.inbox, account: channel.account) }

    def answer_with(error)
      allow_any_instance_of(Whatsapp::SendOnWhatsappService).to receive(:perform).and_raise(error) # rubocop:disable RSpec/AnyInstance
    end

    it 'tries again only when the request never left, and then fails' do
      message
      answer_with(Errno::ECONNREFUSED)
      expect { described_class.perform_now(message.id) }.to have_enqueued_job(described_class)
      expect(message.reload).not_to be_failed

      perform_enqueued_jobs(only: described_class) { described_class.perform_later(message.id) }
      expect(message.reload).to be_failed
      expect(OutreachDispatch.find_by(message_id: message.id)).to have_attributes(status: 'failed', failure_kind: 'network', attempts: 1)
    end

    it 'does not send twice when nobody knows whether it arrived' do
      message
      answer_with(Net::ReadTimeout)
      expect { described_class.perform_now(message.id) }.not_to have_enqueued_job(described_class)
      expect(message.reload).to be_failed
    end
  end
end
