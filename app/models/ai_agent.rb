# == Schema Information
#
# Table name: ai_agents
#
#  id                   :bigint           not null, primary key
#  business_description :text
#  enabled              :boolean          default(FALSE), not null
#  handoff_message      :text
#  instructions         :text
#  name                 :string           default("Assistente"), not null
#  schedule             :string           default("always"), not null
#  settings             :jsonb            not null
#  use_catalog          :boolean          default(TRUE), not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :bigint           not null
#  inbox_id             :bigint
#
# Indexes
#
#  index_ai_agents_on_account_id  (account_id)
#  index_ai_agents_on_inbox_id    (inbox_id)
#
# An AI agent of the company (sales, support, front desk...): it answers
# customers with what the company described (and its catalog), through the
# company's own AI provider, and hands the conversation to the team when it
# can't help or the customer asks for a person. It answers in the inboxes of
# its channels (AiAgentChannel), one agent per inbox.
#
# The columns hold the published configuration; the draft and the history are
# AiAgentVersion rows (AiAgents::Versions). For one answer, AiAgents::Runtime
# builds a read-only copy with a channel's overrides or a draft's settings.
# `inbox_id` is legacy: it mirrors the first channel for a beta.15 rollback.
class AiAgent < ApplicationRecord
  include AiMonthlyBudget
  SCHEDULES = %w[always outside_business_hours].freeze
  # Stored on the conversation once the agent hands it over, so it stays quiet
  # from then on.
  HANDOFF_ATTRIBUTE = 'ai_agent_handed_off'.freeze
  # Short facts about the company, each its own field on the settings screen.
  PROFILE_FIELDS = %w[address service_area payment_methods delivery_info extra_contact].freeze
  PROFILE_FIELD_LIMIT = 1000
  FAQ_LIMIT = 30
  FAQ_QUESTION_LIMIT = 300
  FAQ_ANSWER_LIMIT = 1500

  belongs_to :account
  belongs_to :inbox, optional: true
  has_many :channels, class_name: 'AiAgentChannel', dependent: :destroy
  has_many :versions, class_name: 'AiAgentVersion', dependent: :delete_all
  has_many :knowledge_gaps, class_name: 'AiKnowledgeGap', dependent: :delete_all
  has_many :lab_scenarios, class_name: 'AiLabScenario', dependent: :destroy_async
  has_many :knowledge_sources, class_name: 'AiKnowledgeSource', dependent: :nullify

  validates :name, presence: true, length: { maximum: 60 }
  validates :schedule, inclusion: { in: SCHEDULES }
  validates :business_description, :instructions, length: { maximum: 6000 }
  validates :handoff_message, length: { maximum: 1000 }
  validate :inbox_must_belong_to_account
  validate :settings_must_be_valid

  before_validation :normalize_settings

  # The knowledge revisions the version in use pinned (the runtime copy carries
  # them, like `inbox`). Not a column: it lives in the version's config.
  attr_accessor :knowledge_revision_ids

  # The revisions the agent may use right now: what the runtime copy carries
  # (the draft being tested, or a version already applied). A saved agent with
  # nothing set resolves the published version's pins; without a published
  # version, nil, so the retriever falls back to each source's latest revision.
  def knowledge_revision_ids_for_search
    return knowledge_revision_ids if knowledge_revision_ids

    version = versions.find_by(status: 'published')
    Array(version.config.dig('knowledge', 'revision_ids')) if version
  end

  scope :enabled, -> { where(enabled: true) }

  def handoff_text(conversation_language: nil)
    return handoff_message if handoff_message.present?

    key = 'ai_agents.default_handoff_message'
    language = conversation_language.to_s.tr('-', '_')
    language = { 'pt' => 'pt_BR', 'en' => 'en' }.fetch(language.split('_').first, language)
    candidate = I18n.available_locales.find { |locale| locale.to_s == language }
    locale = I18n.exists?(key, candidate, fallback: false) && candidate if candidate
    locale ||= account.locale || I18n.default_locale
    I18n.t(key, locale: locale)
  end

  def tone
    settings['tone'].presence || 'friendly'
  end

  def reply_length
    settings['reply_length'].presence || 'short'
  end

  # never | moderate | natural. Agents saved with the old on/off switch map
  # "on" to moderate (what the old instructions asked) and "off" to never.
  def emoji_mode
    mode = settings['emoji_mode'].to_s
    return mode if AiAgents::EmojiFilter::MODES.include?(mode)
    return 'moderate' unless settings.key?('use_emojis')

    ActiveModel::Type::Boolean.new.cast(settings['use_emojis']) ? 'moderate' : 'never'
  end

  def use_emojis?
    emoji_mode != 'never'
  end

  def name_timing
    settings['name_timing'].presence || 'when_useful'
  end

  # Whether the agent answers again when the customer returns after the team closed the
  # conversation (AiAgents::Attendance). Off unless the company turns it on.
  def resume_after_close?
    settings['resume_after_close'] == true
  end

  def limits
    AiAgents::Limits.new(self)
  end

  # The ready-made rules turned on; agents saved before rules existed get the
  # defaults.
  def rules
    saved = settings.key?('rules') ? Array(settings['rules']) : AiAgents::Rules::DEFAULT_RULES
    saved - AiAgents::Rules::LEGACY_RULES
  end

  def faq
    Array(settings['faq'])
  end

  def profile
    settings.slice(*PROFILE_FIELDS).compact_blank
  end

  private

  def normalize_settings
    self.settings = AiAgents::SettingsNormalizer.new(settings).perform
  end

  def settings_must_be_valid
    validate_choices
    errors.add(:settings, 'has an unknown rule') unless (rules - AiAgents::Rules::RULES.keys).empty?
    errors.add(:settings, 'has a field that is too long') if profile.values.any? { |v| v.length > PROFILE_FIELD_LIMIT }
    validate_faq
  end

  def validate_choices
    {
      'tone' => AiAgents::Rules::TONES.keys.include?(tone),
      'reply length' => AiAgents::Rules::LENGTHS.key?(reply_length),
      'emoji mode' => AiAgents::EmojiFilter::MODES.include?(emoji_mode),
      'name timing' => AiAgents::Rules::NAME_TIMINGS.key?(name_timing)
    }.each { |label, valid| errors.add(:settings, "has an unknown #{label}") unless valid }
  end

  def validate_faq
    errors.add(:settings, 'has too many frequent questions') if faq.size > FAQ_LIMIT
    return unless faq.any? { |e| e['question'].length > FAQ_QUESTION_LIMIT || e['answer'].length > FAQ_ANSWER_LIMIT }

    errors.add(:settings, 'has a frequent question that is too long')
  end

  def inbox_must_belong_to_account
    return if inbox.nil? || account.nil? || inbox.account_id == account_id

    errors.add(:inbox, 'must belong to the same account')
  end
end
