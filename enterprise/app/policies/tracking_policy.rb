class TrackingPolicy < ApplicationPolicy
  def overview?
    member?
  end

  def journeys?
    member?
  end

  def attribute?
    member?
  end

  private

  def member?
    @account_user.administrator? || @account_user.agent?
  end
end
