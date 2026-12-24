# What a contact agreed to receive. Marketing and service are separate: someone who opted out of
# marketing can still write and be answered, and writing again never brings the marketing consent back.
class ContactCommunicationPreference < ApplicationRecord
  belongs_to :account
  belongs_to :contact

  enum :marketing_status, { unknown: 'unknown', granted: 'granted', revoked: 'revoked' }, prefix: :marketing

  validates :contact_id, uniqueness: true

  # Contacts a campaign must leave out.
  scope :refusing_marketing, -> { marketing_revoked.or(where(do_not_contact: true)) }

  def self.for(contact)
    find_by(contact_id: contact.id) || new(account_id: contact.account_id, contact: contact)
  end

  def refuses_marketing?
    marketing_revoked? || do_not_contact?
  end

  def refused_at
    [marketing_revoked? ? marketing_changed_at : nil, do_not_contact_at].compact.max
  end
end
