# Follows a message after it left: accepted, delivered or refused.
class Outreach::DeliveryMonitor
  pattr_initialize [:message!]

  def perform
    return unless Outreach::ChannelRules.applies_to?(message.inbox)
    # A message held by our own gate has no dispatch: it is not a failure of the provider.
    return if dispatch.nil?

    delivery = Outreach::Delivery.new(dispatch)
    if message.failed? then delivery.failed(failure_kind)
    elsif message.delivered? || message.read? then delivery.delivered(message.source_id)
    elsif message.source_id.present? then delivery.accepted(message.source_id)
    end
  end

  private

  def dispatch
    @dispatch ||= OutreachDispatch.find_by(message_id: message.id) ||
                  (OutreachDispatch.find_by(inbox_id: message.inbox_id, source_id: message.source_id) if message.source_id.present?)
  end

  def failure_kind
    message.failure_kind || Outreach::FailureKind.from_response(text: message.external_error)
  end
end
