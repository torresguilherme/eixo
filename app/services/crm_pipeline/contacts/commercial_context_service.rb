# Everything the commercial panel of a conversation shows, in one response:
# the contact's deals (for switching), and for the active one its stage,
# owner, proposals, Pix charges, receivables, payment summary, tasks, the next
# step and the latest activity. Only records of the active deal are included,
# so two deals never mix their proposals, charges or tasks.
#
# The active deal is, in order: the one asked for, an open deal explicitly
# linked to this conversation, any deal linked to it, the contact's most
# recently active open deal, then the most recent one.
class CrmPipeline::Contacts::CommercialContextService
  DEALS_LIMIT = 20
  RECORDS_LIMIT = 5
  RECENT_EVENTS = 3

  pattr_initialize [:account_user!, :contact!, { conversation: nil, deal_id: nil, now: nil }]

  def perform
    {
      modules: modules,
      deals: deal_list.map { |deal| deal_summary(deal) },
      active_deal_id: active_deal&.id,
      active: active_deal ? active_payload : nil,
      next_step: active_deal ? nil : no_deal_step
    }
  end

  private

  def scope
    @scope ||= CrmPipeline::Contacts::Scope.new(account_user: account_user, contact: contact, conversation: conversation)
  end

  def modules
    @modules ||= %w[crm_pipeline proposals pix finance].index_with { |name| scope.module?(name) }
                                                       .transform_keys { |name| name == 'crm_pipeline' ? :crm : name.to_sym }
  end

  def linked_ids
    @linked_ids ||= conversation ? scope.linked_deal_ids(conversation).pluck(:deal_id) : []
  end

  def deal_list
    @deal_list ||= scope.deals(conversation: conversation)
                        .includes(:pipeline_stage, assignee: { avatar_attachment: :blob }, pipeline: :pipeline_stages)
                        .order(Arel.sql('CASE WHEN deals.status = 0 THEN 0 ELSE 1 END'), updated_at: :desc, id: :desc)
                        .limit(DEALS_LIMIT).to_a
  end

  def active_deal
    return @active_deal if defined?(@active_deal)

    @active_deal = requested_deal || linked_deal || deal_list.find(&:open?) || deal_list.first
  end

  # A deal asked for by id, if this member may see it.
  def requested_deal
    return if deal_id.blank?

    deal_list.find { |deal| deal.id == deal_id.to_i } || scope.deals(conversation: conversation).find_by(id: deal_id)
  end

  def linked_deal
    linked = deal_list.select { |deal| linked_ids.include?(deal.id) }
    linked.find(&:open?) || linked.first
  end

  def deal_summary(deal)
    {
      id: deal.id, name: deal.name, value: deal.value.to_f, currency: deal.currency, status: deal.status,
      linked_to_conversation: linked_ids.include?(deal.id), updated_at: deal.updated_at.to_i,
      pipeline: { id: deal.pipeline_id, name: deal.pipeline.name }, assignee: assignee_json(deal.assignee)
    }.merge(stage_position(deal))
  end

  def stage_position(deal)
    stages = ordered_stages(deal)
    { stage: stage_json(deal.pipeline_stage), stage_index: stages.index(deal.pipeline_stage), open_stage_count: stages.count(&:open?) }
  end

  def ordered_stages(deal)
    deal.pipeline.pipeline_stages.sort_by { |stage| [stage.position, stage.id] }
  end

  def assignee_json(user)
    user && { id: user.id, name: user.name, thumbnail: user.avatar_url }
  end

  def stage_json(stage)
    stage && { id: stage.id, name: stage.name, color: stage.color, stage_type: stage.stage_type, position: stage.position }
  end

  def active_payload
    payment = payment_summary
    {
      deal: deal_detail, stages: ordered_stages(active_deal).map { |stage| stage_json(stage) },
      payment: payment, payments_visible: payments_visible?, tasks: task_counts.merge(next: next_task && task_json(next_task)),
      next_step: next_step(payment), recent_events: recent_events
    }.merge(records_payload)
  end

  def deal_detail
    deal_summary(active_deal).merge(contact_id: active_deal.contact_id, expected_close_date: active_deal.expected_close_date,
                                    probability: active_deal.probability, stage_entered_at: stage_entered_at(active_deal))
  end

  def records_payload
    {
      proposals: proposals.first(RECORDS_LIMIT).map { |proposal| proposal_json(proposal) },
      pix_charges: charges.first(RECORDS_LIMIT).map { |charge| charge_json(charge) },
      receivables: transactions.map { |entry| transaction_json(entry) }
    }
  end

  def stage_entered_at(deal)
    DealStageChange.where(account_id: deal.account_id, deal_id: deal.id).maximum(:changed_at)&.to_i || deal.created_at.to_i
  end

  def proposals
    @proposals ||= proposal_relation.order(created_at: :desc, id: :desc).limit(50).to_a
  end

  # A charge generated from one of the deal's proposals counts even if it was
  # not tied to the deal itself.
  def charges
    @charges ||= charge_relation.order(created_at: :desc, id: :desc).limit(50).to_a
  end

  def transactions
    @transactions ||= transaction_relation.income.includes(:finance_account).order(due_date: :desc, id: :desc).limit(RECORDS_LIMIT)
  end

  def proposal_relation
    @proposal_relation ||= scope.proposals.where(deal_id: active_deal.id)
  end

  def charge_relation
    @charge_relation ||= scope.pix_charges.where(id: active_deal.commercial_pix_charges.select(:id))
  end

  def transaction_relation
    @transaction_relation ||= scope.finance_transactions.where(deal_id: active_deal.id)
                                   .or(scope.finance_transactions.where(pix_charge_id: charge_relation.select(:id)))
  end

  def tasks
    @tasks ||= scope.tasks.where(deal_id: active_deal.id).open.ordered.limit(50).to_a
  end

  def task_counts
    current = now || Time.current
    { open_count: tasks.size, overdue_count: tasks.count { |task| task.due_at < current } }
  end

  def next_task
    tasks.first
  end

  # A colleague's sale: the deal is open to this member, its payments are not.
  def payments_visible?
    scope.payments.deal?(active_deal)
  end

  def payment_summary
    return unless payments_visible?

    CrmPipeline::Deals::PaymentSummary.new(deal: active_deal, proposals: proposal_relation, charges: charge_relation,
                                           transactions: transaction_relation).perform
  end

  def next_step(payment)
    if modules[:finance] && account_user.finance_permission?(:finance_confirm) && (id = charge_relation.unreconciled.pick(:id))
      return { code: 'payment_unrecorded', weight: 105, tone: 'warning', data: { charge_id: id }, candidates: [] }
    end

    CrmPipeline::Deals::NextStepService.new(deal: active_deal, proposals: proposals, charges: charges, tasks: tasks,
                                            payment: payment || { status: 'restricted' }, modules: modules, now: now).perform
  end

  def no_deal_step
    { code: modules[:crm] ? 'no_deal' : 'crm_disabled', weight: 0, tone: 'neutral', data: {}, candidates: [] }
  end

  def recent_events
    return [] unless conversation

    CrmPipeline::Contacts::HistoryService.new(
      scope: scope, per_page: RECENT_EVENTS, deal_id: active_deal.id, categories: %w[sales finance]
    ).perform[:events]
  end

  def proposal_json(proposal)
    { id: proposal.id, number: proposal.number, title: proposal.title, status: proposal.status, total: proposal.total.to_f,
      currency: proposal.currency, valid_until: proposal.valid_until&.iso8601, sent_at: proposal.sent_at&.to_i,
      accepted_at: proposal.accepted_at&.to_i, rejected_at: proposal.rejected_at&.to_i, public_path: proposal.public_path }
  end

  def charge_json(charge)
    { id: charge.id, amount: charge.amount.to_f, status: charge.status, overdue: charge.overdue?, description: charge.description,
      expires_at: charge.expires_at&.to_i, paid_at: charge.paid_at&.to_i, proposal_id: charge.proposal_id,
      public_path: charge.public_path }
  end

  def transaction_json(entry)
    { id: entry.id, amount: entry.amount.to_f, currency: entry.finance_account.currency, status: entry.status, due_date: entry.due_date&.iso8601,
      paid_at: entry.paid_at&.to_i, description: entry.description, pix_charge_id: entry.pix_charge_id }
  end

  def task_json(task)
    { id: task.id, title: task.title, due_at: task.due_at.to_i, assignee_id: task.assignee_id,
      can_update: scope.can_update_task?(task) }
  end
end
