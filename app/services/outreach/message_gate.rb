# Last check before a message reaches the customer. Every sender goes through it: people, Salesbot,
# automations, the AI agent and integrations. A person can always answer a customer who wrote.
class Outreach::MessageGate
  pattr_initialize [:message!]

  # True when the message may go out. A held message is marked as failed, with the reason the team reads.
  def pass?
    reason = hold_reason
    return true if reason.nil?

    Messages::StatusUpdateService.new(message, 'failed', Outreach.reason_text(reason, message.account)).perform
    false
  end

  # The reason to hold the message, or nil. Letting it through also records it.
  def hold_reason
    contact_reason || channel_reason if applies?
  end

  # The record of the message this gate let through, on a WhatsApp inbox.
  def delivery
    Outreach::Delivery.new(rules.dispatch) if rules&.dispatch
  end

  private

  delegate :conversation, :inbox, to: :message
  delegate :contact, to: :conversation
  delegate :automated?, :proactive?, to: :classification

  def applies?
    (message.outgoing? || message.template?) && !message.private? && message.source_id.blank? &&
      message.content_type != 'voice_call' && contact.present? && !inbox.web_widget?
  end

  def preference
    @preference ||= ContactCommunicationPreference.for(contact)
  end

  def classification
    @classification ||= Outreach::Classification.new(message, preference)
  end

  def contact_reason
    return unless proactive?
    return :do_not_contact if preference.do_not_contact?

    marketing_reason if automated?
  end

  def marketing_reason
    return :opted_out if preference.marketing_revoked?

    :no_consent if rules&.policy&.require_consent? && !preference.marketing_granted?
  end

  def channel_reason
    return if rules.nil?

    stopped = rules.stopped if proactive? || automated?
    return stopped if stopped

    (rules.outside_hours if proactive?) || register
  end

  def register
    rules.register(contact: contact, proactive: proactive?, origin: classification.origin, message_id: message.id)
  end

  def rules
    return @rules if defined?(@rules)

    @rules = Outreach::ChannelRules.applies_to?(inbox) ? Outreach::ChannelRules.new(inbox) : nil
  end
end
