# Watches the result of each send on a WhatsApp inbox. After too many failures in a row it pauses
# what is automatic or started by the company and tells the administrators, instead of insisting.
class Outreach::DeliveryMonitor
  # Meta's codes for a rule about that customer (24-hour window, cannot receive, chose not to), not
  # for a problem with the connection.
  RECIPIENT_CODES = /\A(131026|131047|131049|131050)\b/

  pattr_initialize [:message!]

  def perform
    return unless Outreach::ChannelRules.applies_to?(message.inbox)
    return register_failure if message.failed?

    policy.update!(consecutive_failures: 0) if message.source_id.present? && policy.consecutive_failures.positive?
  end

  private

  def about_recipient?
    error = message.external_error.to_s
    window = %i[en pt_BR].map { |locale| I18n.t('errors.whatsapp.message_outside_messaging_window', locale: locale) }
    error.match?(RECIPIENT_CODES) || window.include?(error)
  end

  def policy
    @policy ||= InboxOutreachPolicy.for(message.inbox)
  end

  # A message held by our own gate has no dispatch and is not a failure of the provider.
  def register_failure
    return if about_recipient? || !OutreachDispatch.exists?(message_id: message.id)

    paused = policy.with_lock do
      policy.consecutive_failures += 1
      policy.save!
      threshold = policy.failure_pause_threshold
      next false if policy.paused? || threshold.nil? || policy.consecutive_failures < threshold

      policy.pause!('failures')
      true
    end
    Outreach::Alert.new(message.inbox, 'failures').deliver if paused
  end
end
