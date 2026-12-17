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
    find_by(contact_id: contact.id) || new(account: account, contact: contact)
  end

  # Saves new facts; when another job created the row first, writes over it.
  def store!(new_facts)
    transaction(requires_new: true) { update!(facts: new_facts) }
  rescue ActiveRecord::RecordNotUnique
    self.class.find_by!(contact_id: contact_id).update!(facts: new_facts)
  end

  private

  def contact_must_belong_to_account
    return if contact.nil? || contact.account_id == account_id

    errors.add(:contact, 'must belong to the same account')
  end
end
