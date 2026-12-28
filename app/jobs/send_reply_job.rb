class SendReplyJob < ApplicationJob
  # The provider was never reached, so trying again cannot deliver twice.
  class Unreachable < StandardError; end

  queue_as :high
  retry_on(Unreachable, wait: 15.seconds, attempts: 3) { |job, _error| job.fail_without_answer(Message.find(job.arguments.first)) }

  CHANNEL_SERVICES = {
    'Channel::TwitterProfile' => ::Twitter::SendOnTwitterService,
    'Channel::TwilioSms' => ::Twilio::SendOnTwilioService,
    'Channel::Line' => ::Line::SendOnLineService,
    'Channel::Telegram' => ::Telegram::SendOnTelegramService,
    'Channel::Whatsapp' => ::Whatsapp::SendOnWhatsappService,
    'Channel::Sms' => ::Sms::SendOnSmsService,
    'Channel::Instagram' => ::Instagram::SendOnInstagramService,
    'Channel::Tiktok' => ::Tiktok::SendOnTiktokService,
    'Channel::Email' => ::Email::SendOnEmailService,
    'Channel::WebWidget' => ::Messages::SendEmailNotificationService,
    'Channel::Api' => ::Messages::SendEmailNotificationService
  }.freeze

  def perform(message_id)
    message = Message.find(message_id)
    # Already refused, by a rule or by the provider. Trying again starts by clearing the failure.
    return if message.failed?
    return refuse_suspended(message) if message.account.suspended?
    return unless Outreach::MessageGate.new(message: message).pass?

    channel_name = message.conversation.inbox.channel.class.to_s

    Captain::Conversation::AgentMessageTranslationService.new(message: message).perform if message.content_attributes['translation_pending']

    if channel_name == 'Channel::FacebookPage'
      send_on_facebook_page(message)
    else
      service_class = CHANNEL_SERVICES[channel_name]
      return unless service_class

      deliver(message) { service_class.new(message: message).perform }
    end

    Proposals::RecordMessageSendService.new(message).perform
  end

  def fail_without_answer(message)
    Messages::StatusUpdateService.new(message, 'failed', I18n.t('outreach.no_provider_answer', locale: message.account.locale)).perform
  end

  private

  # On WhatsApp, a send without an answer may have arrived. It fails for a person to decide, instead of
  # running again and reaching the customer twice.
  def deliver(message, &)
    return yield unless Outreach::ChannelRules.applies_to?(message.inbox)

    yield
  rescue *Outreach::FailureKind::NOT_SENT
    raise Unreachable
  rescue *Outreach::FailureKind::NO_ANSWER
    fail_without_answer(message)
  end

  # Last gate before the customer: covers greetings, bots and anything queued before the suspension.
  def refuse_suspended(message)
    return if message.private? || message.incoming? || message.activity?

    Messages::StatusUpdateService.new(message, 'failed', I18n.t('errors.account.suspended')).perform
  end

  def send_on_facebook_page(message)
    if message.conversation.additional_attributes['type'] == 'instagram_direct_message'
      ::Instagram::Messenger::SendOnInstagramService.new(message: message).perform
    else
      ::Facebook::SendOnFacebookService.new(message: message).perform
    end
  end
end
