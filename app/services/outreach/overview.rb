# What the inbox settings show about a WhatsApp connection today, counted from EIXO's own records.
class Outreach::Overview
  def initialize(inbox)
    @inbox = inbox
    @policy = InboxOutreachPolicy.for(inbox)
    @status = Outreach::ConnectionStatus.new(inbox)
  end

  def as_json(*)
    { connection: connection, policy: policy, today: today }
  end

  private

  def connection
    {
      kind: @status.kind, state: @status.state, checked_at: @status.checked_at,
      last_sent_at: last_sent_at,
      last_received_at: messages.incoming.maximum(:created_at),
      consecutive_failures: @policy.consecutive_failures,
      last_failure_kind: @policy.last_failure_kind
    }
  end

  def policy
    @policy.as_json(only: %w[daily_proactive_limit daily_new_contact_limit hours_enabled hours_start hours_end hours_days
                             require_consent failure_pause_threshold paused_at pause_reason risk_acknowledged_at])
           .merge(paused_by: @policy.paused_by&.name, timezone: @policy.time_zone.tzinfo.name)
  end

  def today
    dispatches = @policy.dispatches_today
    {
      received: messages.incoming.where(created_at: @policy.beginning_of_day..).count,
      held: held.count, **outcomes(dispatches), replies: dispatches.replies.count, proactive: dispatches.proactive.count,
      new_contacts: dispatches.new_contacts.count, origins: dispatches.group(:origin).count
    }
  end

  def outcomes(dispatches)
    count = dispatches.group(:status).count
    count.default = 0
    { attempted: count.values.sum, sent: count['sent'] + count['delivered'], delivered: count['delivered'], failed: count['failed'],
      pending: count['attempted'] }
  end

  # Messages EIXO itself did not let out, by a rule of the channel or of the contact.
  def held
    outgoing.failed.where(created_at: @policy.beginning_of_day..)
            .where.not(id: OutreachDispatch.where(inbox_id: @inbox.id).where.not(message_id: nil).select(:message_id))
  end

  # Campaigns have no message; what was sent before this version has no dispatch.
  def last_sent_at
    [OutreachDispatch.where(inbox_id: @inbox.id, status: %w[sent delivered]).maximum(:created_at),
     outgoing.where.not(source_id: [nil, '']).where.not(status: :failed).maximum(:created_at)].compact.max
  end

  def messages
    @inbox.messages.reorder(nil)
  end

  def outgoing
    messages.where(message_type: [:outgoing, :template], private: false)
  end
end
