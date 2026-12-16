# The AI agents answer customers in the company's name and spend its OpenAI
# credit, so only administrators manage them.
class AiAgentPolicy < ApplicationPolicy
  def index?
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
end
