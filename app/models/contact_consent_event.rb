# History of the decisions behind a contact's communication preference. Rows are never edited.
class ContactConsentEvent < ApplicationRecord
  DECISIONS = %w[granted revoked blocked unblocked].freeze
  SOURCES = %w[customer_message conversation form in_person phone contract import other].freeze

  belongs_to :account
  belongs_to :contact
  belongs_to :recorded_by, class_name: 'User', optional: true

  enum :purpose, { marketing: 'marketing', all_contact: 'all_contact' }, prefix: true

  validates :decision, inclusion: { in: DECISIONS }
  validates :source, inclusion: { in: SOURCES }
  validates :note, length: { maximum: 500 }

  before_update { raise ActiveRecord::ReadOnlyRecord }
end
