# A saved configuration of an AI agent: its identity, behavior, instructions,
# frequent questions, company profile and each channel's overrides (see
# AiAgent#config_snapshot). Real conversations use the published one, copied
# into the agent's own columns on publish. An agent has at most one draft;
# restoring an old version copies it into the draft, never straight into use.
#
# Not versioned, because they must act at once whatever version is in use:
# the company pause, channel modes and schedules, usage limits, and turning
# off or deleting knowledge and memory.
class AiAgentVersion < ApplicationRecord
  STATUSES = %w[draft published archived].freeze

  belongs_to :account
  belongs_to :ai_agent
  belongs_to :created_by, class_name: 'User', optional: true
  belongs_to :published_by, class_name: 'User', optional: true

  validates :status, inclusion: { in: STATUSES }
  validates :number, numericality: { only_integer: true, greater_than: 0 }
  validates :note, length: { maximum: 500 }

  scope :history, -> { where.not(status: 'draft').order(number: :desc) }

  def revision
    "#{id}-#{updated_at.iso8601(6)}"
  end

  def draft?
    status == 'draft'
  end

  def published?
    status == 'published'
  end
end
