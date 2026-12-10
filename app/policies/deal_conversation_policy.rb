class DealConversationPolicy < ApplicationPolicy
  def index?
    member?
  end

  def create?
    member?
  end

  def destroy?
    member?
  end

  private

  def member?
    @account_user.administrator? || @account_user.agent?
  end
end
