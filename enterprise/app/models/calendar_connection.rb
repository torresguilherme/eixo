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

  def token_expired?
    return true if token_expires_at.blank?

    token_expires_at <= Time.current + 5.minutes
  end

  private

  def user_must_belong_to_account
    return if user.nil? || account_id.nil? || account.account_users.exists?(user_id: user_id)

    errors.add(:user, 'must belong to the same account')
  end
end
