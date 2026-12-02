class CalendarConnectionPolicy < ApplicationPolicy
  def index?
    member?
  end

  def authorization?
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
