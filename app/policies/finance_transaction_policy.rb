class FinanceTransactionPolicy < ApplicationPolicy
  def index?
    member?
  end

  def show?
    member?
  end

  def summary?
    member?
  end

  def history?
    member?
  end

  def export?
    member?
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

  def refund?
    @account_user.administrator?
  end

  private

  def member?
    @account_user.administrator? || @account_user.agent?
  end
end
