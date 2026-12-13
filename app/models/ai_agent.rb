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
#  use_catalog          :boolean          default(TRUE), not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :bigint           not null
#  inbox_id             :bigint           not null
#
# Indexes
#
#  index_ai_agents_on_account_id  (account_id)
#  index_ai_agents_on_inbox_id    (inbox_id) UNIQUE
#
# The EIXO AI agent of one inbox: it answers customers with what the company
# described (and its catalog), in the company's own OpenAI account, and hands
# the conversation to the team when it can't help or the customer asks for a
# person.
class AiAgent < ApplicationRecord
  SCHEDULES = %w[always outside_business_hours].freeze
  # Stored on the conversation once the agent hands it over, so it stays quiet
  # from then on.
  HANDOFF_ATTRIBUTE = 'ai_agent_handed_off'.freeze

  belongs_to :account
  belongs_to :inbox

  validates :name, presence: true, length: { maximum: 60 }
  validates :schedule, inclusion: { in: SCHEDULES }
  validates :inbox_id, uniqueness: true
  validates :business_description, :instructions, length: { maximum: 6000 }
  validates :handoff_message, length: { maximum: 1000 }
  validate :inbox_must_belong_to_account

  scope :enabled, -> { where(enabled: true) }

  # Whether the agent should answer right now, given its schedule and the
  # inbox's business hours.
  def on_duty?
    return false unless enabled?
    return true if schedule == 'always'

    inbox.out_of_office?
  end

  def handoff_text
    handoff_message.presence || I18n.t('ai_agents.default_handoff_message', locale: account.locale || I18n.default_locale)
  end

  private

  def inbox_must_belong_to_account
    return if inbox.nil? || account.nil? || inbox.account_id == account_id

    errors.add(:inbox, 'must belong to the same account')
  end
end
