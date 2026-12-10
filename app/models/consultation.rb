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
  validate :professional_must_be_free, if: -> { scheduled? && professional_id.present? && scheduled_at.present? }

  scope :ordered, -> { order(scheduled_at: :desc, id: :desc) }
  scope :scheduled_from, ->(time) { where(arel_table[:scheduled_at].gteq(time)) }
  scope :scheduled_until, ->(time) { where(arel_table[:scheduled_at].lteq(time)) }

  private

  def professional_must_belong_to_account
    return if professional.nil? || account_id.nil? || account.account_users.exists?(user_id: professional_id)

    errors.add(:professional, 'must belong to the same account')
  end

  # Consultations have no duration, so a professional is double-booked when two
  # scheduled consultations start in the same minute.
  def professional_must_be_free
    same_slot = Consultation.scheduled
                            .where(account_id: account_id, professional_id: professional_id)
                            .where(scheduled_at: scheduled_at.beginning_of_minute..scheduled_at.end_of_minute)
                            .where.not(id: id)
    return unless same_slot.exists?

    errors.add(:base, I18n.t('errors.consultations.professional_busy'))
  end

  def contact_must_belong_to_account
    return if contact.nil? || account_id.nil? || contact.account_id == account_id

    errors.add(:contact, 'must belong to the same account')
  end
end
