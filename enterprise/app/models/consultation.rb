class Consultation < ApplicationRecord
  STATUSES = { scheduled: 0, completed: 1, canceled: 2 }.freeze

  belongs_to :account
  belongs_to :contact
  belongs_to :professional, class_name: 'User', optional: true
  belongs_to :created_by, class_name: 'User', optional: true

  enum :status, STATUSES, validate: true

  validates :scheduled_at, presence: true
  validate :professional_must_belong_to_account
  validate :contact_must_belong_to_account

  scope :ordered, -> { order(scheduled_at: :desc, id: :desc) }
  scope :scheduled_from, ->(time) { where(arel_table[:scheduled_at].gteq(time)) }
  scope :scheduled_until, ->(time) { where(arel_table[:scheduled_at].lteq(time)) }

  private

  def professional_must_belong_to_account
    return if professional.nil? || account_id.nil? || account.account_users.exists?(user_id: professional_id)

    errors.add(:professional, 'must belong to the same account')
  end

  def contact_must_belong_to_account
    return if contact.nil? || account_id.nil? || contact.account_id == account_id

    errors.add(:contact, 'must belong to the same account')
  end
end
