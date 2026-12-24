# The company's own sending controls for one WhatsApp inbox: how much it starts per day, when,
# and whether sending is paused. They are internal limits, not limits that WhatsApp considers safe.
class InboxOutreachPolicy < ApplicationRecord
  PAUSE_REASONS = %w[manual failures restricted].freeze
  EDITABLE_ATTRS = [:daily_proactive_limit, :daily_new_contact_limit, :hours_enabled, :hours_start, :hours_end,
                    :require_consent, :failure_pause_threshold, { hours_days: [] }].freeze
  NO_FAILURES = { consecutive_failures: 0, last_failure_kind: nil, failed_after_acceptance: false, failed_contact_ids: [] }.freeze
  TIME_FORMAT = /\A([01]\d|2[0-3]):[0-5]\d\z/

  belongs_to :account
  belongs_to :inbox
  belongs_to :paused_by, class_name: 'User', optional: true
  belongs_to :risk_acknowledged_by, class_name: 'User', optional: true

  validates :inbox_id, uniqueness: true
  validates :daily_proactive_limit, :daily_new_contact_limit,
            numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 100_000 }, allow_nil: true
  validates :failure_pause_threshold, numericality: { only_integer: true, in: 2..100 }, allow_nil: true
  validates :hours_start, :hours_end, format: { with: TIME_FORMAT }
  validates :pause_reason, inclusion: { in: PAUSE_REASONS }, allow_nil: true
  validate :validate_hours

  def self.for(inbox)
    find_by(inbox_id: inbox.id) || create_or_find_by!(inbox_id: inbox.id) { |policy| policy.account_id = inbox.account_id }
  end

  def paused?
    paused_at.present?
  end

  def pause!(reason, user: nil)
    update!(paused_at: Time.current, pause_reason: reason, paused_by: user) unless paused?
  end

  def resume!
    update!(paused_at: nil, pause_reason: nil, paused_by: nil, **NO_FAILURES)
  end

  def clear_failures!
    update!(NO_FAILURES)
  end

  def register_failure!(kind, contact_id:, after_acceptance:)
    update!(consecutive_failures: consecutive_failures + 1, last_failure_kind: kind, failed_after_acceptance: after_acceptance,
            failed_contact_ids: failed_contact_ids | [contact_id])
  end

  def too_many_failures?
    failure_pause_threshold.present? && consecutive_failures >= failure_pause_threshold
  end

  # The inbox keeps UTC until someone sets its business hours; the account's zone is the better guess then.
  def time_zone
    names = [inbox.timezone, account.reporting_timezone].compact_blank
    zone = names.find { |name| name != 'UTC' } || 'UTC'
    ActiveSupport::TimeZone[zone] || ActiveSupport::TimeZone['UTC']
  end

  def beginning_of_day
    time_zone.now.beginning_of_day
  end

  def within_hours?(time = Time.current)
    return true unless hours_enabled?

    local = time.in_time_zone(time_zone)
    hours_days.include?(local.wday) && local.strftime('%H:%M').between?(hours_start, hours_end)
  end

  def dispatches_today
    OutreachDispatch.where(inbox_id: inbox_id, created_at: beginning_of_day..)
  end

  private

  def validate_hours
    self.hours_days = Array(hours_days).uniq.sort
    errors.add(:hours_days, :invalid) unless hours_days.all? { |day| day.to_i.between?(0, 6) }
    return unless hours_enabled?

    errors.add(:hours_days, :blank) if hours_days.empty?
    errors.add(:hours_end, :invalid) if hours_end.to_s <= hours_start.to_s
  end
end
