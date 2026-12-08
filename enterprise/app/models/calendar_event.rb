# == Schema Information
#
# Table name: calendar_events
#
#  id                            :bigint           not null, primary key
#  description                   :text
#  ends_at                       :datetime
#  google_sync_error             :string
#  google_synced_at              :datetime
#  kind                          :integer          default("meeting"), not null
#  location                      :string
#  reminder_minutes_before       :integer
#  reminder_sent_at              :datetime
#  starts_at                     :datetime         not null
#  status                        :integer          default("scheduled"), not null
#  title                         :string           not null
#  created_at                    :datetime         not null
#  updated_at                    :datetime         not null
#  account_id                    :bigint           not null
#  assigned_to_id                :bigint
#  contact_id                    :bigint
#  created_by_id                 :bigint
#  deal_id                       :bigint
#  google_calendar_connection_id :bigint
#  google_event_id               :string
#
# Indexes
#
#  index_calendar_events_on_account_id                     (account_id)
#  index_calendar_events_on_account_id_and_assigned_to_id  (account_id,assigned_to_id)
#  index_calendar_events_on_account_id_and_starts_at       (account_id,starts_at)
#  index_calendar_events_on_account_id_and_status          (account_id,status)
#  index_calendar_events_on_assigned_to_id                 (assigned_to_id)
#  index_calendar_events_on_contact_id                     (contact_id)
#  index_calendar_events_on_created_by_id                  (created_by_id)
#  index_calendar_events_on_deal_id                        (deal_id)
#  index_calendar_events_on_google_calendar_connection_id  (google_calendar_connection_id)
#
class CalendarEvent < ApplicationRecord
  KINDS = { meeting: 0, task: 1, reminder: 2 }.freeze
  STATUSES = { scheduled: 0, done: 1, canceled: 2 }.freeze
  # Lead times (in minutes) offered for the email reminder, from a quarter of an
  # hour to a full day before the event.
  REMINDER_MINUTES = [15, 30, 60, 120, 1440].freeze
  MAX_REMINDER_MINUTES = REMINDER_MINUTES.max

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
  validates :reminder_minutes_before, inclusion: { in: REMINDER_MINUTES }, allow_nil: true
  validate :ends_at_must_follow_starts_at
  validate :associations_must_belong_to_account

  scope :ordered, -> { order(starts_at: :asc, id: :asc) }
  scope :starts_from, ->(time) { where(arel_table[:starts_at].gteq(time)) }
  scope :starts_until, ->(time) { where(arel_table[:starts_at].lteq(time)) }
  # Events whose contact can still be reminded: scheduled, with a contact email
  # available and a lead time configured, and not reminded yet.
  scope :pending_reminders, lambda {
    where(status: :scheduled, reminder_sent_at: nil)
      .where.not(contact_id: nil)
      .where.not(reminder_minutes_before: nil)
  }

  before_save :reset_reminder_on_reschedule, if: -> { starts_at_changed? || reminder_minutes_before_changed? }

  # Every persisted change is pushed to the assigned agent's Google Calendar,
  # but only when the account already has a connected calendar. The synced
  # bookkeeping columns are written with `update_columns`, so they never loop
  # back into this callback.
  after_commit :enqueue_google_sync, on: [:create, :update]

  # Whether the reminder for this event should be sent at `now`: the event is
  # still scheduled and its lead time has arrived but it has not started yet.
  def reminder_due?(now)
    return false if reminder_sent_at.present? || status != 'scheduled'
    return false if reminder_minutes_before.blank? || starts_at.blank?
    return false if starts_at <= now

    starts_at - reminder_minutes_before.minutes <= now
  end

  def duration_minutes
    return if starts_at.blank? || ends_at.blank?

    ((ends_at - starts_at) / 60).round
  end

  # Google Calendar requires an end time; fall back to a short default so a
  # missing value does not block the push.
  def effective_ends_at
    ends_at.presence || (starts_at + 30.minutes)
  end

  private

  # Moving the event (or changing its lead time) makes the previous send stale,
  # so the reminder can fire again for the new schedule.
  def reset_reminder_on_reschedule
    self.reminder_sent_at = nil
  end

  def ends_at_must_follow_starts_at
    return if starts_at.blank? || ends_at.blank?
    return if ends_at > starts_at

    errors.add(:ends_at, 'must be after the start time')
  end

  def associations_must_belong_to_account
    { contact: contact, deal: deal }.each { |attribute, record| add_cross_account_error(record, attribute) }
    return if assigned_to.nil? || account_id.nil? || account.account_users.exists?(user_id: assigned_to_id)

    errors.add(:assigned_to, 'must belong to the same account')
  end

  def add_cross_account_error(record, attribute)
    return if record.nil? || account_id.nil? || record.account_id == account_id

    errors.add(attribute, 'must belong to the same account')
  end

  def enqueue_google_sync
    # Sync when the account can reach Google, and also when this event still
    # has a remote copy to move or remove (e.g. reassigned to an agent without a
    # connected calendar).
    return unless account.calendar_connections.exists? || google_event_id.present?

    CalendarEventSyncJob.perform_later(id)
  end
end
