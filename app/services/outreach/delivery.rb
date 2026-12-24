# Writes what became of a dispatch, always forward, and keeps the channel's run of failures. After too
# many in a row it pauses what is automatic or started by the company and tells the administrators.
class Outreach::Delivery
  attr_reader :dispatch

  def initialize(dispatch)
    @dispatch = dispatch
  end

  # A status webhook about something that has no message in EIXO, such as a campaign.
  def self.report(inbox, source_id:, status:, error: nil, code: nil)
    dispatch = OutreachDispatch.find_by(inbox_id: inbox.id, source_id: source_id) if source_id.present?
    return if dispatch.nil?

    delivery = new(dispatch)
    case status.to_s
    when 'delivered', 'read' then delivery.delivered
    when 'failed' then delivery.failed(Outreach::FailureKind.from_response(text: error, code: code))
    end
  end

  # For senders without a message: the provider's id, or what went wrong.
  def answered(result)
    result.is_a?(String) ? accepted(result) : failed(result || :unknown)
  end

  def link(message)
    dispatch.update!(message_id: message.id) if message.persisted?
  end

  def accepted(source_id)
    return unless advance(from: %w[attempted]) { dispatch.update!(status: :sent, source_id: source_id) }

    # Accepted proves the credential and the network, not that messages arrive.
    clear_failures if !policy.failed_after_acceptance? && policy.consecutive_failures.positive?
  end

  def delivered(source_id = dispatch.source_id)
    return unless advance(from: %w[attempted sent failed]) { dispatch.update!(status: :delivered, source_id: source_id, failure_kind: nil) }

    clear_failures if policy.consecutive_failures.positive?
  end

  def failed(kind)
    return unless advance(from: %w[attempted sent]) { dispatch.update!(status: :failed, failure_kind: kind) }

    count(kind.to_s) if Outreach::FailureKind::ABOUT_CHANNEL.include?(kind.to_s)
  end

  private

  def advance(from:)
    dispatch.with_lock do
      next false unless from.include?(dispatch.status)

      yield
      true
    end
  end

  def policy
    @policy ||= InboxOutreachPolicy.for(dispatch.inbox)
  end

  def clear_failures
    policy.with_lock { policy.clear_failures! }
  end

  def count(kind)
    reason = policy.with_lock do
      # The same customer failing again for a reason nobody explained says nothing new about the channel.
      next if kind == 'unknown' && policy.failed_contact_ids.include?(dispatch.contact_id)

      policy.register_failure!(kind, contact_id: dispatch.contact_id, after_acceptance: dispatch.source_id.present?)
      pause(kind)
    end
    Outreach::Alert.new(dispatch.inbox, reason).deliver if reason
  end

  # A restriction announced by the platform is not something to insist on.
  def pause(kind)
    reason = 'restricted' if kind == 'restricted'
    reason ||= 'failures' if policy.too_many_failures?
    return if reason.nil? || policy.paused?

    policy.pause!(reason)
    reason
  end
end
