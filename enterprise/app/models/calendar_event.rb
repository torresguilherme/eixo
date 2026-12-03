class CalendarEvent < ApplicationRecord
  KINDS = { meeting: 0, task: 1, reminder: 2 }.freeze
  STATUSES = { scheduled: 0, done: 1, canceled: 2 }.freeze

  belongs_to :account
  belongs_to :contact, optional: true
  belongs_to :deal, optional: true
  belongs_to :assigned_to, class_name: 'User', optional: true
  belongs_to :created_by, class_name: 'User', optional: true
  # The connection whose Google Calendar currently holds the synced copy. It is
  # kept even after the event is reassigned so the remote copy can be moved or
  # removed reliably.
  belongs_to :google_calendar_connection, class_name: 'CalendarConnection', optional: true

  enum :kind, KINDS, validate: true
  enum :status, STATUSES, validate: true

  validates :title, presence: true, length: { maximum: 255 }
  validates :starts_at, presence: true
  validate :ends_at_must_follow_starts_at
  validate :associations_must_belong_to_account

  scope :ordered, -> { order(starts_at: :asc, id: :asc) }
  scope :starts_from, ->(time) { where(arel_table[:starts_at].gteq(time)) }
  scope :starts_until, ->(time) { where(arel_table[:starts_at].lteq(time)) }

  # Every persisted change is pushed to the assigned agent's Google Calendar,
  # but only when the account already has a connected calendar. The synced
  # bookkeeping columns are written with `update_columns`, so they never loop
  # back into this callback.
  after_commit :enqueue_google_sync, on: [:create, :update]

  def duration_minutes
    return if starts_at.blank? || ends_at.blank?

    ((ends_at - starts_at) / 60).round
  end

  # Google Calendar requires an end time; fall back to a short default so a
  # missing value does not block the push.
  def effective_ends_at
    ends_at.presence || starts_at + 30.minutes
  end

  private

  def ends_at_must_follow_starts_at
    return if starts_at.blank? || ends_at.blank?
    return if ends_at > starts_at

    errors.add(:ends_at, 'must be after the start time')
  end

  def associations_must_belong_to_account
    [contact, deal].each do |record|
      next if record.nil? || account_id.nil? || record.account_id == account_id

      errors.add(record.class.model_name.param_key.to_sym, 'must belong to the same account')
    end

    return if assigned_to.nil? || account_id.nil? || account.account_users.exists?(user_id: assigned_to_id)

    errors.add(:assigned_to, 'must belong to the same account')
  end

  def enqueue_google_sync
    # Sync when the account can reach Google, and also when this event still
    # has a remote copy to move or remove (e.g. reassigned to an agent without a
    # connected calendar).
    return unless account.calendar_connections.exists? || google_event_id.present?

    CalendarEventSyncJob.perform_later(id)
  end
end
