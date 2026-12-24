# One message the gate let through on a WhatsApp inbox. The unique indexes keep a retried job
# from counting twice and a campaign from reaching the same contact twice.
class OutreachDispatch < ApplicationRecord
  belongs_to :account
  belongs_to :inbox
  belongs_to :contact

  scope :proactive, -> { where(proactive: true) }
  scope :replies, -> { where(proactive: false) }
  scope :new_contacts, -> { where(new_contact: true) }
end
