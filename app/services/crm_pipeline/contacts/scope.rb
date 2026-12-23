# What one member of an account may see of a contact's commercial life.
#
# Every relation is built from the account (tenant isolation) and passes the
# member's deal visibility: with "each agent sees their own deals" on, a
# proposal, Pix charge, task or finance entry tied to a deal the agent cannot
# see is left out, even when it names this contact. Payments follow the stricter
# rule of Finance::Access (their own sales, unless Finance was opened to them). Records with no deal stay
# visible, as they do on their own module pages. Modules that are switched off
# return nothing.
class CrmPipeline::Contacts::Scope
  pattr_initialize [:account_user!, :contact!, { conversation: nil }]

  def account
    contact.account
  end

  def module?(name)
    account.feature_enabled?(name)
  end

  def crm?
    module?('crm_pipeline')
  end

  def payments
    @payments ||= Finance::Access.new(account: account, account_user: account_user)
  end

  def visible_deals
    return account.deals.none unless crm?

    account.deals.visible_to(account_user)
  end

  # The contact's deals, plus any deal explicitly linked to one of the given
  # conversations (a deal can be opened from a chat with someone else).
  def deals(conversation: @conversation)
    own = visible_deals.where(contact_id: contact.id)
    return own if conversation.nil?

    own.or(visible_deals.where(id: linked_deal_ids(conversation)))
  end

  def linked_deal_ids(conversation)
    DealConversation.where(account_id: account.id, conversation_id: conversation.id).select(:deal_id)
  end

  def deal_ids
    @deal_ids ||= deals.pluck(:id)
  end

  def proposals
    return account.proposals.none unless module?('proposals')

    restrict(account.proposals.where(contact_id: contact.id).or(account.proposals.where(deal_id: deal_ids)))
  end

  def pix_charges
    return account.pix_charges.none unless module?('pix')

    charges = payments.pix_charges
    candidates = charges.where(contact_id: contact.id).or(charges.where(deal_id: deal_ids))
                        .or(charges.where(proposal_id: proposals.select(:id)))
    visible_charge_deals(candidates)
  end

  def finance_transactions
    return account.finance_transactions.none unless module?('finance')

    entries = payments.transactions
    related = entries.where(contact_id: contact.id).or(entries.where(deal_id: deal_ids))
    direct = related.where(pix_charge_id: nil)
    restrict(direct.or(entries.where(pix_charge_id: pix_charges.select(:id))))
  end

  def tasks
    return account.crm_tasks.none unless crm?

    restrict(account.crm_tasks.where(contact_id: contact.id).or(account.crm_tasks.where(deal_id: deal_ids)))
  end

  # Conversations the member can open (inbox membership, team and role rules).
  def conversations
    Conversations::PermissionFilterService.new(
      account.conversations.where(contact_id: contact.id), account_user.user, account
    ).perform
  end

  def notes
    contact.notes
  end

  def can_update_task?(task)
    CrmTaskPolicy.new(user_context, task).update?
  end

  private

  def user_context
    { user: account_user.user, account: account, account_user: account_user }
  end

  # Keeps records without a deal and those whose deal this member can see.
  def restrict(relation)
    relation.where(deal_id: nil).or(relation.where(deal_id: visible_deals.select(:id)))
  end

  def visible_charge_deals(relation)
    allowed = restrict(relation)
    hidden_proposals = account.proposals.where.not(deal_id: nil).where.not(deal_id: visible_deals.select(:id))
    allowed.where(proposal_id: nil).or(allowed.where.not(proposal_id: hidden_proposals.select(:id)))
  end
end
