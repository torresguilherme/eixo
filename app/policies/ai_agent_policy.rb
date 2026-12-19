# The AI agents answer customers in the company's name and spend its AI
# provider credit, so only administrators manage them: agents, channels,
# drafts and versions, the provider and the company-wide pause.
class AiAgentPolicy < ApplicationPolicy
  def index?
    @account_user.administrator?
  end

  def show?
    @account_user.administrator?
  end

  def publish?
    @account_user.administrator?
  end

  def restore?
    @account_user.administrator?
  end

  def create?
    @account_user.administrator?
  end

  def update?
    @account_user.administrator?
  end

  def destroy?
    @account_user.administrator?
  end

  def review?
    @account_user.administrator?
  end

  def execution?
    @account_user.administrator?
  end

  def run?
    @account_user.administrator?
  end

  def paid?
    @account_user.administrator?
  end

  def preview?
    @account_user.administrator?
  end

  def api_key?
    @account_user.administrator?
  end

  def provider?
    @account_user.administrator?
  end

  def models?
    @account_user.administrator?
  end

  # Actions of the agent's knowledge base (nested controller), which the same
  # administrators manage as the rest of the agent.
  def reprocess?
    @account_user.administrator?
  end

  def content?
    @account_user.administrator?
  end

  def conflicts?
    @account_user.administrator?
  end

  def resolve?
    @account_user.administrator?
  end
end
