# Shared by the controllers nested under one AI agent.
class Api::V1::Accounts::AiAgents::BaseController < Api::V1::Accounts::BaseController
  before_action -> { check_authorization(AiAgent) }
  before_action :fetch_ai_agent

  private

  def fetch_ai_agent
    @ai_agent = Current.account.ai_agents.find(params[:ai_agent_id])
  end

  def versions
    @versions ||= AiAgents::Versions.new(@ai_agent, user: Current.user)
  end
end
