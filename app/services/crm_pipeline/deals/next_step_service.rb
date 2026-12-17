# The one thing worth doing next on a deal, from the records it already has.
#
# Deterministic and explainable: every rule below looks at real state only
# (deal status, task due dates, proposal status and validity, Pix status and
# expiry, the payment summary) and, when it applies, proposes a step with a
# fixed weight. The heaviest wins; ties keep the order of RULES. Every rule
# that applied is returned in `candidates`, so the choice can be shown and
# tested. Nothing is inferred from conversation text and no rule ever treats
# money as received unless a charge or a finance entry says so.
#
# Weights reflect urgency: something already late (an overdue task, a Pix that
# expired unpaid, a proposal past its validity) beats something about to be
# late (expires within a day or two), which beats waiting on the customer,
# which beats planning ahead.
class CrmPipeline::Deals::NextStepService
  EXPIRING_PIX_WINDOW = 24.hours
  EXPIRING_PROPOSAL_DAYS = 2
  PROPOSAL_FOLLOW_UP_DAYS = 3

  RULES = %i[
    deal_lost task_overdue pix_expiring pix_expired proposal_expired proposal_expiring
    payment_partial proposal_accepted_unbilled payment_missing pix_pending task_due_today proposal_waiting
    proposal_sent no_next_action post_sale task_upcoming payment_settled
  ].freeze

  pattr_initialize [:deal!, :proposals!, :charges!, :tasks!, :payment!, :modules!, { now: nil }]

  def perform
    found = RULES.filter_map { |rule| send(rule) }
    best = found.max_by.with_index { |step, index| [step[:weight], -index] }
    return nil if best.nil?

    best.merge(candidates: found.sort_by.with_index { |step, index| [-step[:weight], index] }.pluck(:code))
  end

  private

  def current
    @current ||= now || Time.current
  end

  def step(code, weight, tone, data = {})
    { code: code.to_s, weight: weight, tone: tone, data: data }
  end

  def open?
    deal.open?
  end

  def open_tasks
    @open_tasks ||= tasks.reject(&:completed_at).sort_by { |task| [task.due_at, task.id] }
  end

  def task_data(task)
    { task_id: task.id, title: task.title, due_at: task.due_at.to_i }
  end

  def pix?
    modules[:pix]
  end

  def pending_charges
    @pending_charges ||= charges.select(&:pending?).sort_by { |charge| [charge.expires_at || Time.zone.at(0), charge.id] }
  end

  def charge_data(charge)
    { charge_id: charge.id, amount: charge.amount.to_f, expires_at: charge.expires_at&.to_i }
  end

  def sent_proposals
    @sent_proposals ||= proposals.select(&:sent?).sort_by { |proposal| [proposal.sent_at || proposal.created_at, proposal.id] }
  end

  def proposal_data(proposal)
    { proposal_id: proposal.id, number: proposal.number, total: proposal.total.to_f, currency: proposal.currency,
      valid_until: proposal.valid_until&.iso8601, sent_at: proposal.sent_at&.to_i }
  end

  def accepted_proposal
    proposals.select(&:accepted?).max_by { |proposal| [proposal.accepted_at || proposal.updated_at, proposal.id] }
  end

  def today
    current.to_date
  end

  # A lost deal: nothing to push. Shown so the panel never suggests selling to it.
  def deal_lost
    step(:deal_lost, 1000, 'neutral') if deal.lost?
  end

  def task_overdue
    task = open_tasks.find { |candidate| candidate.due_at < current }
    step(:task_overdue, 100, 'danger', task_data(task)) if task
  end

  def pix_expiring
    charge = pending_charges.find { |candidate| candidate.expires_at&.between?(current, current + EXPIRING_PIX_WINDOW) }
    step(:pix_expiring, 90, 'warning', charge_data(charge)) if charge
  end

  # The latest charge ran out unpaid and nothing replaced it.
  def pix_expired
    return unless pix? && pending_charges.empty? && payment[:status] != 'settled'

    latest = charges.max_by { |charge| [charge.created_at, charge.id] }
    step(:pix_expired, 85, 'danger', charge_data(latest)) if lapsed?(latest)
  end

  def lapsed?(charge)
    charge.present? && (charge.expired? || charge.overdue?)
  end

  def proposal_expired
    return if accepted_proposal || !open?

    proposal = past_validity_proposal
    step(:proposal_expired, 80, 'danger', proposal_data(proposal)) if proposal
  end

  # A sent proposal past its validity date, else (nothing out) one marked expired.
  def past_validity_proposal
    late = sent_proposals.find { |candidate| candidate.valid_until.present? && candidate.valid_until < today }
    late || (sent_proposals.empty? ? proposals.select(&:expired?).max_by(&:id) : nil)
  end

  def proposal_expiring
    proposal = sent_proposals.find { |candidate| candidate.valid_until&.between?(today, today + EXPIRING_PROPOSAL_DAYS) }
    step(:proposal_expiring, 75, 'warning', proposal_data(proposal)) if proposal
  end

  # Part of the money arrived (a deposit, one of several charges) and no
  # charge is out for the rest.
  def payment_partial
    return unless payment[:status] == 'partial' && pending_charges.empty?

    step(:payment_partial, 72, 'warning', remaining_amount: payment[:remaining_amount], paid_amount: payment[:paid_amount],
                                          reference_amount: payment[:reference_amount], can_charge: pix?)
  end

  def proposal_accepted_unbilled
    proposal = accepted_proposal
    return unless proposal && open? && payment[:status] == 'none' && pending_charges.empty?
    return if billed?(proposal)

    step(:proposal_accepted_unbilled, 70, 'info', proposal_data(proposal).merge(can_charge: pix?))
  end

  def billed?(proposal)
    charges.any? { |charge| charge.proposal_id == proposal.id && (charge.paid? || charge.pending?) }
  end

  def pix_pending
    charge = pending_charges.first
    step(:pix_pending, 65, 'warning', charge_data(charge)) if charge
  end

  def task_due_today
    task = open_tasks.find { |candidate| candidate.due_at >= current && candidate.due_at.to_date == today }
    step(:task_due_today, 60, 'info', task_data(task)) if task
  end

  def proposal_waiting
    proposal = sent_proposals.find { |candidate| candidate.sent_at && candidate.sent_at <= current - PROPOSAL_FOLLOW_UP_DAYS.days }
    step(:proposal_waiting, 55, 'warning', proposal_data(proposal)) if proposal && open?
  end

  def proposal_sent
    proposal = sent_proposals.last
    step(:proposal_sent, 45, 'info', proposal_data(proposal)) if proposal && open?
  end

  # An open deal with nothing scheduled and nothing out with the customer.
  def no_next_action
    return unless open? && open_tasks.empty? && sent_proposals.empty? && pending_charges.empty?
    return if accepted_proposal

    step(:no_next_action, 40, 'neutral', can_propose: modules[:proposals])
  end

  # Won with an amount, but no money recorded and no charge out: the sale is
  # closed, the payment is not. Never shown as paid.
  def payment_missing
    return unless deal.won? && payment_unrecorded?

    step(:payment_missing, 68, 'warning', reference_amount: payment[:reference_amount], can_charge: pix?)
  end

  # Won, nothing left to collect, and no follow-up planned.
  def post_sale
    return unless deal.won? && open_tasks.empty? && payment[:status] != 'partial' && !payment_unrecorded?

    step(:post_sale, 35, 'neutral')
  end

  def payment_unrecorded?
    payment[:status] == 'none' && payment[:reference_amount].to_f.positive? && pending_charges.empty? &&
      (pix? || modules[:finance])
  end

  def task_upcoming
    task = open_tasks.find { |candidate| candidate.due_at >= current }
    step(:task_upcoming, 25, 'neutral', task_data(task)) if task
  end

  def payment_settled
    return unless payment[:status] == 'settled'

    step(:payment_settled, 20, 'success', paid_amount: payment[:paid_amount])
  end
end
