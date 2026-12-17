# The money side of one deal, kept apart from its commercial status: a won
# deal may still have a balance to receive (a deposit, the first of several
# charges), and this summary says so instead of reading "won" as "paid".
#
# Reference amount: the accepted proposal's total, else the deal value.
# Received: paid Pix charges plus income booked by hand in Finance (entries
# created by a paid charge are not counted twice). Pending Pix, planned
# receivables and the remaining balance are reported separately.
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
      pending_amount: sum(charges.select(&:pending?)).to_f,
      planned_amount: sum(transactions.select { |entry| entry.income? && entry.planned? }).to_f,
      remaining_amount: remaining_amount.to_f,
      status: status
    }
  end

  def accepted_proposal
    @accepted_proposal ||= proposals.select(&:accepted?).max_by { |proposal| [proposal.accepted_at || proposal.updated_at, proposal.id] }
  end

  def reference_amount
    @reference_amount ||= accepted_proposal ? accepted_proposal.total : deal.value
  end

  def paid_amount
    @paid_amount ||= sum(charges.select(&:paid?)) +
                     sum(transactions.select { |entry| entry.income? && entry.paid? && entry.pix_charge_id.nil? })
  end

  def remaining_amount
    [reference_amount - paid_amount, 0].max
  end

  def status
    return 'none' if paid_amount.zero?
    return 'received' unless reference_amount.positive?

    paid_amount >= reference_amount ? 'settled' : 'partial'
  end

  private

  def currency
    accepted_proposal&.currency.presence || deal.currency.presence || 'BRL'
  end

  def sum(records)
    records.sum(BigDecimal(0), &:amount)
  end
end
