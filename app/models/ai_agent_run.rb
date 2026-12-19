# One attempt of the AI agent to answer a customer (or a test in the
# simulator). The unique (conversation, trigger message) pair makes answering
# idempotent: a repeated job, a Sidekiq retry or a duplicated webhook finds the
# run already claimed or finished. The numbers feed usage limits and
# monitoring; no message text is kept here.
class AiAgentRun < ApplicationRecord
  STATUSES = %w[running sent handed_off skipped failed suggested].freeze
  # A run still "running" after this long was abandoned (worker restarted).
  STALE_AFTER = 2.minutes

  belongs_to :account
  belongs_to :ai_agent, optional: true
  belongs_to :ai_agent_version, optional: true
  belongs_to :inbox, optional: true
  has_many :reviews, class_name: 'AiAgentRunReview', dependent: :delete_all
  belongs_to :conversation, optional: true

  validates :status, inclusion: { in: STATUSES }

  scope :since, ->(time) { where(created_at: time..) }

  # Claims the answer to `message` for the job `job_id`. Returns the run, or
  # nil when another job owns it or it is already done. The insert runs in a
  # savepoint, so a duplicate never aborts a caller's transaction.
  def self.claim(message:, agent:, job_id:, **attributes)
    conversation = message.conversation
    transaction(requires_new: true) do
      create!(account: conversation.account, inbox_id: conversation.inbox_id, ai_agent_id: agent.id,
              conversation: conversation, trigger_message_id: message.id, claimed_by: job_id,
              started_at: Time.current, channel_type: conversation.inbox.channel_type, **attributes)
    end
  rescue ActiveRecord::RecordNotUnique
    take_over(message, agent, job_id, **attributes) if attributes[:status].in?([nil, 'running'])
  end

  # Same job retried, or a run left behind by a worker that died. The
  # conditional update makes sure only one job wins.
  def self.take_over(message, agent, job_id, **attributes)
    run = find_by(conversation_id: message.conversation_id, trigger_message_id: message.id)
    return if run.nil? || !run.running? || run.usage_month?
    return unless run.claimed_by == job_id || run.stale?

    identity = { ai_agent_id: agent.id, inbox_id: message.inbox_id, ai_agent_version_id: attributes[:ai_agent_version_id] }
    taken = where(id: run.id, status: 'running', claimed_by: run.claimed_by, started_at: run.started_at, usage_month: nil)
            .update_all(identity.merge(claimed_by: job_id, started_at: Time.current, updated_at: Time.current)) # rubocop:disable Rails/SkipsModelValidations
    taken == 1 ? run.reload : nil
  end

  def finish!(status, reason: nil, **attributes)
    update!(status: status, outcome_reason: reason, finished_at: Time.current, **attributes)
  end

  def add_guard_codes(codes)
    self.guard_codes = (guard_codes + Array(codes).map(&:to_s)).uniq
  end

  def stale?
    running? && started_at.present? && started_at < STALE_AFTER.ago
  end

  def running?
    status == 'running'
  end
end
