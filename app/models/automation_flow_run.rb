# == Schema Information
#
# Table name: automation_flow_runs
#
#  id                  :bigint           not null, primary key
#  branch_path         :jsonb            not null
#  next_position       :integer          default(0), not null
#  resume_at           :datetime
#  skip_reason         :string
#  status              :string           default("running"), not null
#  variables           :jsonb            not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  account_id          :bigint           not null
#  automation_flow_id  :bigint           not null
#  awaiting_message_id :bigint
#  conversation_id     :bigint
#  deal_id             :bigint
#
# Indexes
#
#  index_automation_flow_runs_on_account_id            (account_id)
#  index_automation_flow_runs_on_automation_flow_id    (automation_flow_id)
#  index_automation_flow_runs_on_awaiting_message_id   (awaiting_message_id)
#  index_automation_flow_runs_on_conversation_id       (conversation_id)
#  index_automation_flow_runs_on_deal_id               (deal_id)
#  index_automation_flow_runs_on_status_and_resume_at  (status,resume_at)
#
# One flow moving through one subject. A run survives restarts: a `wait` step parks it
# with `resume_at`, and the resume job picks it up from `next_position`. `branch_path` is
# the stack of if/else branches the run is inside, so a wait inside a branch also resumes
# from the right place.
class AutomationFlowRun < ApplicationRecord
  # A run waiting longer than this is abandoned instead of resumed (bounds backlog replay).
  RESUME_WINDOW = 3.days
  # An `ask` step waits at most this long for an answer before the run is skipped, so a
  # silent contact never leaves a run parked forever.
  AWAIT_REPLY_WINDOW = 1.day
  # Terminal runs are purged after this to keep the table bounded.
  RETENTION_WINDOW = 30.days

  belongs_to :account
  belongs_to :automation_flow
  belongs_to :conversation, optional: true
  belongs_to :deal, optional: true

  enum :status, { running: 'running', waiting: 'waiting', completed: 'completed', skipped: 'skipped' }

  scope :due, -> { waiting.where(resume_at: ..Time.current) }
  scope :for_enabled_accounts, -> { joins(:account).merge(Account.active.feature_crm_pipeline) }
  scope :awaiting_reply, -> { waiting.where.not(awaiting_message_id: nil) }

  def self.purge_terminal!
    where(status: [statuses[:completed], statuses[:skipped]], updated_at: ...RETENTION_WINDOW.ago)
      .in_batches(of: 1000).delete_all
  end

  # A person took the conversation: the flows that stop on an agent reply let go of it.
  def self.stop_for_person!(conversation)
    where(conversation_id: conversation.id, status: %w[running waiting])
      .joins(:automation_flow).where(automation_flows: { stop_on_agent_reply: true })
      .find_each { |run| run.update!(status: :skipped, skip_reason: 'agent_replied') }
  end

  # Whether a flow is still asking the customer something in this conversation. A run that
  # gave up on bad answers stays parked until its window ends, but no longer replies.
  def self.asking?(conversation)
    return false unless conversation.account.feature_enabled?('crm_pipeline')

    awaiting_reply.joins(:automation_flow).merge(AutomationFlow.active).where(conversation_id: conversation.id)
                  .any? { |run| run.variables.to_h['__validation_attempts'].to_i <= AutomationFlows::AnswerService::MAX_ATTEMPTS }
  end

  # Atomic claim: only one worker moves a waiting run into running, so a run re-enqueued by an
  # overlapping sweep cannot replay the steps after its wait. Refreshes updated_at as the claim.
  def claim_resume!
    with_lock do
      next false unless waiting? && resume_at.present? && resume_at <= Time.current

      update!(status: :running, resume_at: nil, awaiting_message_id: nil, updated_at: Time.current)
      true
    end
  end

  # Claims a run parked on an `ask` when its answer arrives, ahead of the timeout. Only the
  # first answer wins: the message id is cleared as the claim, so a later answer to the same
  # question finds no run and is ignored.
  def claim_answer!(message_id)
    with_lock do
      next false unless waiting? && awaiting_message_id == message_id

      update!(status: :running, resume_at: nil, awaiting_message_id: nil, updated_at: Time.current)
      true
    end
  end

  # True while the run is parked on an `ask` step waiting for the contact's answer.
  def awaiting_reply?
    waiting? && awaiting_message_id.present?
  end

  # The conversation or deal the flow is moving through.
  def subject
    deal || conversation
  end
end
