class FinanceCategoryPolicy < ApplicationPolicy
  def index?
    @account_user.finance_permission?(:finance_view)
  end

  alias show? index?

  def create?
    @account_user.administrator?
  end

  def update?
    @account_user.administrator?
  end

  def destroy?
    @account_user.administrator?
  end
end
