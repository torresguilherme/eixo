# The rules of a WhatsApp inbox: pause, connection, hours and daily limits. Every answer is nil
# (go ahead) or the reason to hold the message.
class Outreach::ChannelRules
  def self.applies_to?(inbox)
    inbox.whatsapp? || (inbox.twilio? && inbox.channel.whatsapp?)
  end

  def initialize(inbox)
    @inbox = inbox
  end

  def policy
    @policy ||= InboxOutreachPolicy.for(@inbox)
  end

  def stopped
    return :paused if policy.paused?

    :disconnected if Outreach::ConnectionStatus.new(@inbox).down?
  end

  def outside_hours
    :outside_hours unless policy.within_hours?
  end

  attr_reader :dispatch

  # Counts and records under the inbox lock, so parallel workers cannot go over a limit.
  def register(contact:, proactive:, origin:, message_id: nil, campaign_id: nil)
    policy.with_lock do
      @dispatch = registered(contact, message_id, campaign_id)
      next repeated if @dispatch

      new_contact = proactive && new_contact?(contact)
      reason = refusal(new_contact) if proactive
      next reason if reason

      @dispatch = OutreachDispatch.create!(account_id: @inbox.account_id, inbox_id: @inbox.id, contact_id: contact.id, message_id: message_id,
                                           campaign_id: campaign_id, proactive: proactive, new_contact: new_contact, origin: origin)
      nil
    end
  end

  private

  def registered(contact, message_id, campaign_id)
    return OutreachDispatch.find_by(campaign_id: campaign_id, contact_id: contact.id) if campaign_id

    OutreachDispatch.find_by(message_id: message_id) if message_id
  end

  def repeated
    return :already_sent if @dispatch.campaign_id

    @dispatch.try_again! if @dispatch.failed?
    nil
  end

  # The lock has just reloaded the policy: a batch already running sees a pause that came meanwhile.
  def refusal(new_contact)
    return :paused if policy.paused?
    return :daily_limit if reached?(policy.daily_proactive_limit, policy.dispatches_today.proactive)

    :new_contact_limit if new_contact && reached?(policy.daily_new_contact_limit, policy.dispatches_today.new_contacts)
  end

  def reached?(limit, dispatches)
    limit.present? && dispatches.count >= limit
  end

  def new_contact?(contact)
    !OutreachDispatch.exists?(inbox_id: @inbox.id, contact_id: contact.id) &&
      !Message.incoming.exists?(inbox_id: @inbox.id, sender: contact)
  end
end
