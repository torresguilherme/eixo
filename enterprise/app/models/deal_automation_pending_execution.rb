# == Schema Information
#
# Table name: deal_automation_pending_executions
#
#  id                 :bigint           not null, primary key
#  due_at             :datetime         not null
#  episode_key        :string           not null
#  skip_reason        :string
#  status             :integer          default("pending"), not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_id         :bigint           not null
#  automation_rule_id :bigint           not null
#  deal_id            :bigint           not null
#
# Indexes
#
#  index_deal_automation_pending_executions_on_account_id          (account_id)
#  index_deal_automation_pending_executions_on_automation_rule_id  (automation_rule_id)
#  index_deal_automation_pending_executions_on_deal_id             (deal_id)
#  index_deal_pending_executions_on_status_and_due_at              (status,due_at)
#  index_deal_pending_executions_on_status_and_updated_at          (status,updated_at)
#  uniq_deal_pending_execution_episode                             (automation_rule_id,deal_id,episode_key) UNIQUE
#
# The business-event counterpart of AutomationRulePendingExecution. Deal events do not carry
# the conversation state that the conversation queue keys its episodes on, so this queue keeps
# its own, much simpler episode: the deal state the rule was armed for (a stage, a closed status
# or the deal's creation). It mirrors the claim/sweep/retention guarantees of that engine.
class DealAutomationPendingExecution < ApplicationRecord
  # Rows older than this never fire (bounds backlog replay after downtime).
  DUE_WINDOW = 3.days
  # A processing row whose lock is older than this is treated as abandoned and reclaimed.
  STALE_PROCESSING_TIMEOUT = 15.minutes
  # Terminal rows are purged after this to keep the table bounded.
  RETENTION_WINDOW = 30.days

  belongs_to :automation_rule
  belongs_to :deal
  belongs_to :account

  # `processing` is claimed but not yet acting, so it is safe to reclaim and retry. `executing`
  # means the actions are running: a row that dies there is never replayed, because the actions
  # are customer-facing (messages, emails, webhooks) and repeating them is worse than dropping them.
  enum :status, { pending: 0, processing: 1, executed: 2, skipped: 3, executing: 4 }

  scope :stale_processing, -> { processing.where(updated_at: ...STALE_PROCESSING_TIMEOUT.ago) }
  scope :sweepable, -> { pending.where(due_at: ..Time.current).or(stale_processing) }
  scope :abandoned, -> { executing.where(updated_at: ...STALE_PROCESSING_TIMEOUT.ago) }
  scope :for_enabled_accounts, -> { joins(:account).merge(Account.feature_delayed_automations) }

  # Arms the rule for the deal's current episode. The wait is measured from when the qualifying
  # event happened (last_activity_at for a move/close, created_at for a create), not when this
  # possibly-backlogged listener runs, so a late dispatch still fires on schedule.
  def self.schedule(rule:, deal:, event:)
    key = episode_key_for(deal, event)
    anchor = anchor_for(deal, event)
    create!(automation_rule: rule, deal: deal, account_id: deal.account_id, episode_key: key,
            due_at: rule.execution_delay.minutes.since(anchor))
  rescue ActiveRecord::RecordNotUnique
    # The episode is already armed; a repeated event for the same state keeps its first clock.
    nil
  end

  def self.anchor_for(deal, event)
    event == 'deal_created' ? deal.created_at : (deal.last_activity_at.presence || Time.current)
  end

  # Episode keys identify the deal state a rule waits on; when the deal no longer matches, the
  # episode ended and the pending action is cancelled at fire time.
  def self.episode_key_for(deal, event)
    case event
    when 'deal_created'
      "created:#{microsecond_stamp(deal.created_at)}"
    when 'deal_closed'
      "closed:#{deal.status}"
    else
      "stage:#{deal.pipeline_stage_id}"
    end
  end

  # Microsecond integer, not a float: epoch seconds carry ~16 significant digits, past float64's
  # precision, so an in-memory timestamp and its DB-reloaded value would round differently.
  def self.microsecond_stamp(time)
    time&.strftime('%s%6N') || '0'
  end

  def self.purge_terminal!
    where(status: [statuses[:executed], statuses[:skipped]], updated_at: ...RETENTION_WINDOW.ago)
      .in_batches(of: 1000).delete_all
  end

  # Rows that came due while an account had delayed automations paused would expire the moment the
  # sweep reaches them on resume. Reset their clock so pause/resume replays them (still subject to
  # the fire-time episode/condition re-checks) instead of silently dropping them.
  def self.reschedule_paused(account)
    overdue = pending.or(stale_processing).where(account_id: account.id, due_at: ...DUE_WINDOW.ago)
    overdue.find_each { |row| row.update!(status: :pending, due_at: Time.current) }
  end

  # Atomic claim: only one worker can move a row into processing, so a row re-enqueued by an
  # overlapping sweep cannot double-execute. Refreshing updated_at renews the lock.
  def claim!
    with_lock do
      next false unless claimable?

      update!(status: :processing, updated_at: Time.current)
      true
    end
  end

  def episode_current?
    self.class.episode_key_for(deal, automation_rule.event_name) == episode_key
  end

  def stale_processing?
    processing? && updated_at < STALE_PROCESSING_TIMEOUT.ago
  end

  def terminal?
    executed? || skipped?
  end

  private

  def claimable?
    (pending? && due_at <= Time.current) || stale_processing?
  end
end
