class AiAgentRunReview < ApplicationRecord
  RATINGS = %w[correct incorrect incomplete unnecessary_handoff appropriate_block inappropriate_block naturalness memory].freeze

  belongs_to :account
  belongs_to :ai_agent_run
  belongs_to :user

  validates :rating, inclusion: { in: RATINGS }
  validates :note, length: { maximum: 500 }
  validate :same_account

  private

  def same_account
    errors.add(:ai_agent_run, :invalid) if ai_agent_run && ai_agent_run.account_id != account_id
  end
end
