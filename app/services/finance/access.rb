# Which payments a member may see outside the Finance module.
#
# With `finance_view` (or as administrator), all of them. Without it, only the
# ones of their own sales: a payment follows the owner of its deal, a deal with
# no owner belongs to everybody, and a payment with no deal belongs to whoever
# created it (the proposal or the charge). Expenses are never included.
#
# Deals keep their own visibility rule on top of this one (`Deal.visible_to`).
# Without a member (a job, a webhook) nothing is restricted.
class Finance::Access
  pattr_initialize [:account!, :account_user!]

  def full?
    account_user.nil? || account_user.finance_permission?(:finance_view)
  end

  def deals
    visible = account.deals.visible_to(account_user)
    full? ? visible : visible.where(assignee_id: [account_user.user_id, nil])
  end

  def deal?(deal)
    full? || [account_user.user_id, nil].include?(deal.assignee_id)
  end

  def proposals
    visible = account.proposals.visible_to(account_user)
    return visible if full?

    visible.where(deal_id: deals.select(:id)).or(visible.where(deal_id: nil, created_by_id: account_user.user_id))
  end

  def proposal?(proposal)
    proposals.exists?(id: proposal.id)
  end

  def pix_charges
    charges = account.pix_charges
    return charges if full?

    without_deal = charges.where(deal_id: nil)
    loose_proposals = account.proposals.where(deal_id: nil)
    charges.where(deal_id: deals.select(:id))
           .or(without_deal.where(proposal_id: proposals.select(:id)))
           .or(without_deal.where(created_by_id: account_user.user_id, proposal_id: nil))
           .or(without_deal.where(created_by_id: account_user.user_id, proposal_id: loose_proposals.select(:id)))
  end

  def transactions
    entries = account.finance_transactions
    return entries if full?

    receipts = own_entries.income
    receipts.or(entries.where(reversal_of_id: receipts.select(:id)))
  end

  private

  def own_entries
    entries = account.finance_transactions
    entries.where(deal_id: deals.select(:id)).or(entries.where(pix_charge_id: pix_charges.select(:id)))
  end
end
