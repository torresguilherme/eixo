class CatalogStockMovementPolicy < ApplicationPolicy
  def index?
    member?
  end

  def show?
    member?
  end

  # Agents record sales and consumption, so registering movements is open to any
  # account member.
  def create?
    member?
  end

  def destroy?
    @account_user.administrator?
  end

  private

  def member?
    @account_user.administrator? || @account_user.agent?
  end
end
