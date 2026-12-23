class CalendarConnection < ApplicationRecord
  PROVIDERS = { google_calendar: 0 }.freeze
  STATUSES = { connected: 0, disconnected: 1, error: 2 }.freeze

  # Encryption is optional in self-hosted installs; mirror Integrations::Hook.
  encrypts :access_token, :refresh_token if Chatwoot.encryption_configured?

  belongs_to :account
  belongs_to :user

  # Keep the synced events pointing at a live connection; a deleted connection
  # leaves them ownerless instead of dangling.
  has_many :calendar_events, foreign_key: :google_calendar_connection_id, dependent: :nullify, inverse_of: false

  enum :provider, PROVIDERS, validate: true
  enum :status, STATUSES, validate: true

  validates :user_id, uniqueness: { scope: [:account_id, :provider] }
  validate :user_must_belong_to_account

  UPCOMING_LIMIT = 200

  # After connecting (again), sends what was scheduled while there was no working connection.
  def sync_upcoming_events
    events = account.calendar_events.scheduled.where(assigned_to_id: user_id, starts_at: Time.current..)
    events.where(google_event_id: nil).or(events.where.not(google_sync_error: nil))
          .order(:starts_at).limit(UPCOMING_LIMIT).ids.each { |id| CalendarEventSyncJob.perform_later(id) }
  end

  def token_expired?
    return true if token_expires_at.blank?

    token_expires_at <= 5.minutes.from_now
  end

  private

  def user_must_belong_to_account
    return if user.nil? || account_id.nil? || account.account_users.exists?(user_id: user_id)

    errors.add(:user, 'must belong to the same account')
  end
end
