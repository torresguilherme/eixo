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
      last_sent_at: outgoing.where.not(source_id: [nil, '']).where.not(status: :failed).maximum(:created_at),
      last_received_at: messages.incoming.maximum(:created_at),
      consecutive_failures: @policy.consecutive_failures
    }
  end

  def policy
    @policy.as_json(only: %w[daily_proactive_limit daily_new_contact_limit hours_enabled hours_start hours_end hours_days
                             require_consent failure_pause_threshold paused_at pause_reason risk_acknowledged_at])
           .merge(paused_by: @policy.paused_by&.name, timezone: @policy.time_zone.tzinfo.name)
  end

  def today
    sent_today = outgoing.where(created_at: @policy.beginning_of_day..)
    {
      received: messages.incoming.where(created_at: @policy.beginning_of_day..).count,
      replies: @policy.dispatches_today.replies.count,
      proactive: @policy.dispatches_today.proactive.count,
      new_contacts: @policy.dispatches_today.new_contacts.count,
      failed: sent_today.failed.count,
      pending: sent_today.sent.where(source_id: [nil, '']).count
    }
  end

  def messages
    @inbox.messages.reorder(nil)
  end

  def outgoing
    messages.where(message_type: [:outgoing, :template], private: false)
  end
end
