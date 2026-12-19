# Facts about a contact that outlive one conversation (name, city, company,
# preferences), each with its source, date and confirmation status. See
# AiAgents::Memory::FactSet for the rules: what the customer states beats what
# the model infers, and an inference never replaces a confirmed fact.
class AiContactMemory < ApplicationRecord
  belongs_to :account
  belongs_to :contact

  validate :contact_must_belong_to_account

  # The saved memory, or an unsaved empty one: nothing is written until there
  # is something to keep.
  def self.for(contact, account: contact.account)
    find_by(account_id: account.id, contact_id: contact.id) || new(account: account, contact: contact)
  end

  def self.lock_for(contact)
    memory = find_or_create_by!(account_id: contact.account_id, contact_id: contact.id)
    memory.with_lock { yield memory }
  end

  def clear_derived_state!
    AiConversationState.where(account_id: account_id, contact_id: contact_id).delete_all
  end

  private

  def contact_must_belong_to_account
    return if contact.nil? || contact.account_id == account_id

    errors.add(:contact, 'must belong to the same account')
  end
end
