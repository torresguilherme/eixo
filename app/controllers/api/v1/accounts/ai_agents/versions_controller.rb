# The agent's published versions, newest first, and restoring one into the
# draft (never straight into use).
class Api::V1::Accounts::AiAgents::VersionsController < Api::V1::Accounts::AiAgents::BaseController
  before_action :fetch_version, only: [:show, :restore]

  def index
    @versions = @ai_agent.versions.history.includes(:published_by)
  end

  # The version and what it changed from the one before it.
  def show
    @previous = @ai_agent.versions.history.where(number: ...@version.number).first
  end

  def restore
    @draft = versions.restore!(@version)
    @published = versions.published
    render 'api/v1/accounts/ai_agents/drafts/show'
  end

  private

  def fetch_version
    @version = @ai_agent.versions.history.find(params[:id])
  end
end
