class AiReplySuggestion < ApplicationRecord
  STATUSES = %w[queued generating ready blocked stale sent discarded].freeze
  LIFETIME = 30.minutes

  belongs_to :account
  belongs_to :conversation
  belongs_to :trigger_message, class_name: 'Message'
  belongs_to :ai_agent_version
  belongs_to :ai_agent_run
  belongs_to :reviewed_by, class_name: 'User', optional: true

  validates :status, inclusion: { in: STATUSES }

  def expired?
    timeout = status.in?(%w[queued generating]) ? AiAgentRun::STALE_AFTER : LIFETIME
    created_at <= timeout.ago
  end

  def active?
    !expired? && status.in?(%w[queued generating ready])
  end

  def close!(status, reviewer: nil)
    update!(status: status, content: nil, reviewed_by: reviewer)
  end
end
