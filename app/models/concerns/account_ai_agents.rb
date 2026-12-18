# The company's AI agents and their company-wide settings (pause).
module AccountAiAgents
  extend ActiveSupport::Concern

  included do
    has_many :ai_agents, dependent: :destroy_async
    has_one :ai_account_setting, dependent: :destroy
  end
end
