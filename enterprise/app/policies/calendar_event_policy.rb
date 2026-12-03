class CalendarEventPolicy < ApplicationPolicy
  def index?
    member?
  end

  def show?
    member?
  end

  def create?
    member?
  end

  def update?
    member?
  end

  def destroy?
    @account_user.administrator?
  end

  def sync?
    member?
  end

  private

  def member?
    @account_user.administrator? || @account_user.agent?
  end
end
