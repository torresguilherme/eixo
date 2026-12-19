# Where an AI agent answers: one inbox, how (auto: it answers; suggest: it
# drafts answers for the team to approve; off), when, and what this channel
# changes in the agent's behavior (handover message, extra instructions and
# rules). An inbox has at most one agent, so a conversation never gets two
# automatic answers.
#
# mode and schedule take effect at once. The behavior overrides in `settings`
# are part of the agent's versions: they change when a draft is published.
class AiAgentChannel < ApplicationRecord
  MODES = %w[auto suggest off].freeze
  OVERRIDES = %w[handoff_message instructions rules].freeze
  OVERRIDE_TEXT_LIMIT = 2000

  belongs_to :account
  belongs_to :ai_agent
  belongs_to :inbox

  validates :mode, inclusion: { in: MODES }
  validates :schedule, inclusion: { in: AiAgent::SCHEDULES }
  validates :inbox_id, uniqueness: true
  validate :same_account
  validate :overrides_must_be_valid

  before_validation :normalize_settings
  after_commit :sync_legacy_inbox, on: %i[create destroy]

  # Channels whose agent may still act on a new customer message: not turned
  # off, agent on. The account pause is checked apart (AiAccountSetting).
  scope :active, -> { joins(:ai_agent).where.not(mode: 'off').where(ai_agents: { enabled: true }) }

  # Within the hours it should answer (always, or outside business hours).
  def on_schedule?
    schedule == 'always' || inbox.out_of_office?
  end

  def answers?
    mode == 'auto'
  end

  # Answers by itself right now: agent on, channel in auto, within its
  # schedule, and the company has not paused its agents.
  def answering_now?
    ai_agent.enabled? && answers? && on_schedule? && !AiAccountSetting.paused?(account_id)
  end

  # Publication takes the agent lock before touching its channels.
  def lock_answering_agent
    agent = AiAgent.lock('FOR SHARE').find_by(id: ai_agent_id, account_id: account_id, enabled: true)
    return unless agent

    agent if self.class.lock('FOR SHARE').find_by(id: id, ai_agent_id: agent.id, mode: 'auto')
  end

  def suggests?
    mode == 'suggest'
  end

  def self.clean_overrides(raw)
    raw = (raw || {}).to_h.stringify_keys.slice(*OVERRIDES)
    clean = raw.slice('handoff_message', 'instructions').transform_values { |value| value.to_s.strip }.compact_blank
    clean['rules'] = Array(raw['rules']).map(&:to_s).uniq if raw['rules'].present?
    clean
  end

  private

  def normalize_settings
    self.settings = self.class.clean_overrides(settings)
  end

  def same_account
    errors.add(:inbox, 'must belong to the same account') if inbox && inbox.account_id != account_id
    errors.add(:ai_agent, 'must belong to the same account') if ai_agent && ai_agent.account_id != account_id
  end

  def overrides_must_be_valid
    errors.add(:settings, 'has an unknown rule') unless (Array(settings['rules']) - AiAgents::Rules::RULES.keys).empty?
    return unless settings.slice('handoff_message', 'instructions').values.any? { |value| value.length > OVERRIDE_TEXT_LIMIT }

    errors.add(:settings, 'has a text that is too long')
  end

  # Keeps ai_agents.inbox_id on the agent's first channel; only an image of
  # beta.15 (rollback) still reads it.
  def sync_legacy_inbox
    agent = AiAgent.find_by(id: ai_agent_id)
    agent&.update_column(:inbox_id, agent.channels.order(:id).pick(:inbox_id)) # rubocop:disable Rails/SkipsModelValidations
  end
end
