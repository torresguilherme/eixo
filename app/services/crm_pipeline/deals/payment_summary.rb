# The money side of one deal, kept apart from its commercial status: a won
# deal may still have a balance to receive (a deposit, the first of several
# charges), and this summary says so instead of reading "won" as "paid".
#
# Reference amount: the accepted proposal's total, else the deal value.
# Received: paid Pix charges plus income booked by hand in Finance (entries
# created by a paid charge are not counted twice). Pending Pix, planned
# receivables and the remaining balance are reported separately. Refunds registered in
# Finance come off what was received.
#
# status: none     nothing received yet
#         partial  received less than the reference amount
#         settled  received the reference amount or more
#         received money arrived, but the deal has no amount to compare with
class CrmPipeline::Deals::PaymentSummary
  pattr_initialize [:deal!, :proposals!, :charges!, :transactions!]

  def perform
    {
      currency: currency,
      reference_amount: reference_amount.to_f,
      reference_source: accepted_proposal ? 'proposal' : 'deal',
      paid_amount: paid_amount.to_f,
      pending_amount: pix_amount(:pending).to_f,
      planned_amount: in_currency.income.planned.sum(:amount).to_f,
      remaining_amount: remaining_amount.to_f,
      status: status
    }
  end

  def accepted_proposal
    return @accepted_proposal if defined?(@accepted_proposal)

    table = Proposal.arel_table
    effective_date = Arel::Nodes::NamedFunction.new('COALESCE', [table[:accepted_at], table[:updated_at]])
    @accepted_proposal = proposals.accepted.reorder(effective_date.desc, id: :desc).first
  end

  def reference_amount
    @reference_amount ||= accepted_proposal ? accepted_proposal.total : deal.value
  end

  def paid_amount
    @paid_amount ||= pix_amount(:paid) + manual_paid_amount - refunded_amount
  end

  def remaining_amount
    [reference_amount - paid_amount, 0].max
  end

  def available_for_pix
    return 0 unless currency == 'BRL'

    reserved_pix = charges.paid.or(charges.payable).sum(:amount)
    [reference_amount - manual_paid_amount - reserved_pix + refunded_amount, 0].max
  end

  def status
    return 'none' if paid_amount.zero?
    return 'received' unless reference_amount.positive?

    paid_amount >= reference_amount ? 'settled' : 'partial'
  end

  def currency
    accepted_proposal&.currency.presence || deal.currency.presence || 'BRL'
  end

  private

  def manual_paid_amount
    in_currency.income.paid.where(pix_charge_id: nil, reversal_of_id: nil).sum(:amount)
  end

  # What went back to the customer, whether it came by Pix or was received by hand.
  def refunded_amount
    @refunded_amount ||= in_currency.expense.paid.where.not(reversal_of_id: nil).sum(:amount)
  end

  def pix_amount(status)
    return 0 unless currency == 'BRL'

    charges.where(status: status).sum(:amount)
  end

  def in_currency
    currencies = currency == 'BRL' ? [nil, '', 'BRL'] : [currency]
    transactions.joins(:finance_account).where(finance_accounts: { currency: currencies })
  end
end
