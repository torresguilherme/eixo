# One story per deal, newest first: what was said, what moved in the sale,
# what money changed hands and what the automations did. Each source is read
# once and capped, so a long-lived deal stays a handful of queries.
#
# => [{ kind:, category:, at:, data: {} }, ...]
#    category: conversations | sales | finance | automations
class CrmPipeline::Deals::TimelineService
  LIMIT_PER_SOURCE = 50

  # `account_user` is who will read it: payments and conversations follow what that member may
  # open. Without one (nothing calls it so today) the whole story comes back.
  pattr_initialize [:deal!, { account_user: nil }]

  def perform
    events = [created_event] + stage_events + task_events + conversation_events + automation_events
    events += proposal_events if module?('proposals')
    events += pix_events if module?('pix')
    events += finance_events if module?('finance')
    events.compact.sort_by { |event| -event[:at] }
  end

  private

  def account
    deal.account
  end

  def module?(name)
    account.feature_enabled?(name)
  end

  def event(kind, category, time, data = {})
    return if time.nil?

    { kind: kind, category: category, at: time.to_i, data: data }
  end

  def created_event
    event('deal_created', 'sales', deal.created_at, source: deal.source)
  end

  def stage_events
    deal.deal_stage_changes.includes(:from_stage, :to_stage, :changed_by)
        .order(changed_at: :desc).limit(LIMIT_PER_SOURCE).map do |change|
      event('stage_changed', 'sales', change.changed_at,
            from: change.from_stage&.name, to: change.to_stage&.name,
            status: Deal.statuses.key(change.to_status), from_status: Deal.statuses.key(change.from_status),
            by: change.changed_by&.name, note: change.note)
    end
  end

  def task_events
    account.crm_tasks.where(deal_id: deal.id).order(created_at: :desc).limit(LIMIT_PER_SOURCE).flat_map do |task|
      [event('task_created', 'sales', task.created_at, title: task.title, due_at: task.due_at&.to_i),
       event('task_completed', 'sales', task.completed_at, title: task.title)]
    end
  end

  def conversations
    return deal.conversations if account_user.nil?

    Conversations::PermissionFilterService.new(deal.conversations, account_user.user, account).perform
  end

  def payments
    @payments ||= Finance::Access.new(account: account, account_user: account_user)
  end

  def conversation_events
    conversations.includes(:inbox).order(last_activity_at: :desc).limit(LIMIT_PER_SOURCE).flat_map do |conversation|
      base = { id: conversation.display_id, channel_type: conversation.inbox&.channel_type, inbox: conversation.inbox&.name }
      last = conversation.messages.where(message_type: %i[incoming outgoing]).where(private: false).reorder(created_at: :desc).first
      [event('conversation_linked', 'conversations', conversation.created_at, base),
       last && event('last_message', 'conversations', last.created_at,
                     base.merge(incoming: last.incoming?, preview: last.content.to_s.truncate(140)))]
    end
  end

  def proposals
    @proposals ||= account.proposals.where(deal_id: deal.id).order(created_at: :desc).limit(LIMIT_PER_SOURCE).to_a
  end

  def proposal_events
    proposals.flat_map do |proposal|
      data = { id: proposal.id, number: proposal.number, title: proposal.title, total: proposal.total.to_f, currency: proposal.currency }
      [event('proposal_created', 'sales', proposal.created_at, data),
       event('proposal_sent', 'sales', proposal.sent_at, data),
       event('proposal_accepted', 'sales', proposal.accepted_at, data),
       event('proposal_rejected', 'sales', proposal.rejected_at, data)]
    end
  end

  def pix_charges
    return [] unless module?('pix')

    charges = payments.pix_charges
    @pix_charges ||= charges.where(deal_id: deal.id).or(charges.where(deal_id: nil, proposal_id: proposals.map(&:id)))
                            .order(created_at: :desc).limit(LIMIT_PER_SOURCE).to_a
  end

  def pix_events
    pix_charges.flat_map do |charge|
      data = { id: charge.id, amount: charge.amount.to_f, description: charge.description }
      [event('pix_created', 'finance', charge.created_at, data),
       event('pix_paid', 'finance', charge.paid_at, data)]
    end
  end

  def finance_events
    entries = payments.transactions
    entries.where(pix_charge_id: pix_charges.map(&:id)).or(entries.where(deal_id: deal.id))
           .order(created_at: :desc).limit(LIMIT_PER_SOURCE).map do |entry|
      event('finance_recorded', 'finance', entry.created_at,
            id: entry.id, amount: entry.amount.to_f, kind: entry.kind, description: entry.description)
    end
  end

  def automation_events
    account.automation_flow_runs.where(deal_id: deal.id).includes(:automation_flow)
           .order(created_at: :desc).limit(LIMIT_PER_SOURCE).map do |run|
      event('automation_run', 'automations', run.created_at,
            flow: run.automation_flow&.name, status: run.status, skip_reason: run.skip_reason)
    end
  end
end
