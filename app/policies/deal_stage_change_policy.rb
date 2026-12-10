class DealStageChangePolicy < ApplicationPolicy
  def index?
    member?
  end

  private

  def member?
    @account_user.administrator? || @account_user.agent?
  end
end
