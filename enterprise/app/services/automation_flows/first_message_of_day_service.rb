# Fires the `first_message_of_day` Salesbot trigger when a contact sends their first
# incoming message of the day on a channel. The window is the account's day (its reporting
# time zone): if the contact already wrote on the same inbox earlier today, this is not the
# first message and nothing fires. Scoping to the inbox matches the per-channel intent —
# a contact may reach the same account through several channels in one day.
class AutomationFlows::FirstMessageOfDayService
  pattr_initialize [:account!, :message!]

  def perform
    return unless eligible?

    AutomationFlows::TriggerService.new(
      account: account,
      event_name: 'first_message_of_day',
      conversation: message.conversation
    ).perform
  end

  private

  # Only a plain incoming message from the contact counts: not an echo, an activity, a
  # private note, or the bot's own outgoing message.
  def eligible?
    return false unless message.incoming? && message.conversation.present?
    return false if message.private? || message.activity?

    !earlier_today.exists?
  end

  # An earlier incoming message of the same contact on the same inbox, within the account's
  # local day. `sender_type`/`sender_id` identify the contact and use the sender index.
  def earlier_today
    Message
      .incoming
      .where(account_id: account.id, inbox_id: message.inbox_id,
             sender_type: 'Contact', sender_id: message.sender_id)
      .where(created_at: day_range)
      .where.not(id: message.id)
  end

  def day_range
    start_of_day = Time.current.in_time_zone(timezone).beginning_of_day
    start_of_day..start_of_day.end_of_day
  end

  def timezone
    account.reporting_timezone.presence || Time.zone.name
  end
end
