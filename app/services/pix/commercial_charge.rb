# Writes a charge while its commercial balance is locked by the caller.
class Pix::CommercialCharge
  pattr_initialize [:charge!, { deal: nil, proposal: nil }]

  def self.for_proposal(proposal:, attributes:, created_by:, deal:)
    charge = proposal.pix_charges.build(
      attributes.merge(account_id: proposal.account_id, created_by: created_by, contact_id: proposal.contact_id, deal: deal, status: :pending)
    )
    new(charge: charge, proposal: proposal, deal: deal).perform
  end

  def perform
    validate_proposal_capacity! if proposal
    validate_deal_capacity! if deal
    charge.tap(&:save!)
  end

  def self.capacity_changed?(charge)
    return false unless charge.deal_id? || charge.proposal_id?
    return false unless charge.paid? || (charge.pending? && !charge.overdue?)

    %w[amount deal_id proposal_id status expires_at].any? { |field| charge.will_save_change_to_attribute?(field) }
  end

  private

  def validate_proposal_capacity!
    balance = proposal.total - reserved_by_other_charges
    return if proposal.currency == 'BRL' && (!proposal.total.positive? || !charge.amount || charge.amount <= balance)

    raise_balance_error!('pix.proposal_balance')
  end

  # Paid and still payable, less what was returned to the customer.
  def reserved_by_other_charges
    others = proposal.pix_charges.where.not(id: charge.id)
    others.paid.or(others.payable).sum(:amount) - others.refunded_amount
  end

  def validate_deal_capacity!
    charges = deal.commercial_pix_charges.where.not(id: charge.id)
    summary = CrmPipeline::Deals::PaymentSummary.new(deal: deal, proposals: deal.proposals, charges: charges,
                                                     transactions: deal.finance_transactions)
    raise_balance_error!('pix.deal_balance') if deal.lost? || summary.currency != 'BRL'
    return unless summary.reference_amount.positive? && charge.amount && charge.amount > summary.available_for_pix

    raise_balance_error!('pix.deal_balance')
  end

  def raise_balance_error!(key)
    charge.errors.add(:amount, I18n.t(key))
    raise ActiveRecord::RecordInvalid, charge
  end
end
