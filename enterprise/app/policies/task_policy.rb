class TaskPolicy < ApplicationPolicy
  def index?
    member?
  end

  def create?
    member?
  end

  def update?
    member?
  end

  def complete?
    member?
  end

  def reopen?
    member?
  end

  private

  def member?
    @account_user.administrator? || @account_user.agent?
  end
end
