# frozen_string_literal: true

class HostedDemo < ApplicationRecord
  TRIAL_PERIOD = 10.days
  CONFIRMATION_PERIOD = 3.days
  MARKER = 'hosted_demo'

  belongs_to :account
  belongs_to :user
  has_many :notices, class_name: 'HostedDemoNotice', dependent: :delete_all

  validates :policy_version, :consented_at, presence: true
  validates :account_id, :user_id, uniqueness: true

  scope :reserving_capacity, lambda { |now|
    active_or_retained = where(arel_table[:retention_ends_at].gt(now))
    pending_confirmation = where(starts_at: nil).where(arel_table[:created_at].gt(now - CONFIRMATION_PERIOD))
    active_or_retained.or(pending_confirmation)
  }

  scope :ready_for_deletion, lambda { |now|
    where(retention_ends_at: ..now).or(where(starts_at: nil, created_at: ..(now - CONFIRMATION_PERIOD)))
  }

  def activate!(now = Time.current)
    with_lock do
      return if starts_at || confirmation_expired?(now)

      expiry = now + TRIAL_PERIOD
      update!(starts_at: now, expires_at: expiry, retention_ends_at: expiry + HostedDemo::Configuration.export_period)
      schedule_notices!
    end
  end

  def status_at(now = Time.current)
    return confirmation_expired?(now) ? 'expired' : 'awaiting_confirmation' if starts_at.nil?
    return 'active' if now < expires_at
    return 'export_only' if now < retention_ends_at

    'expired'
  end

  private

  def confirmation_expired?(now)
    now >= created_at + CONFIRMATION_PERIOD
  end

  def schedule_notices!
    dates = {
      started: starts_at, midpoint: starts_at + 5.days, three_days: expires_at - 3.days,
      one_day: expires_at - 1.day, ended: expires_at, export_deadline: retention_ends_at - 1.day
    }
    dates.each { |kind, due_at| notices.create!(kind: kind, due_at: due_at) }
  end
end
