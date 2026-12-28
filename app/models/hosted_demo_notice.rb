# frozen_string_literal: true

class HostedDemoNotice < ApplicationRecord
  KINDS = %w[started midpoint three_days one_day ended export_deadline].freeze
  MAX_ATTEMPTS = 3

  belongs_to :hosted_demo
  validates :kind, inclusion: { in: KINDS }
  validates :due_at, presence: true

  scope :due, lambda { |now|
    joins(:hosted_demo).where(due_at: ..now, attempted_at: nil).where(HostedDemo.arel_table[:retention_ends_at].gt(now))
  }

  # Claim before SMTP. An accepted message with a lost acknowledgement cannot
  # be distinguished from a failed send, so only a refused connection is retried.
  def claim!(now)
    with_lock do
      return false if attempted_at || due_at > now || attempts >= MAX_ATTEMPTS
      return false if hosted_demo.retention_ends_at <= now

      update!(attempted_at: now, attempts: attempts + 1)
      true
    end
  end

  def retry_refused_connection!
    update!(attempted_at: nil) if attempts < MAX_ATTEMPTS
  end
end
