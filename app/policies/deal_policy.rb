class DealPolicy < ApplicationPolicy
  def index?
    member?
  end

  def show?
    member?
  end

  def summary?
    member?
  end

  def timeline?
    member?
  end

  def ai_summary?
    member?
  end

  def create?
    member?
  end

  def update?
    member?
  end

  def move?
    member?
  end

  def reorder?
    member?
  end

  def close?
    member?
  end

  def reopen?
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
