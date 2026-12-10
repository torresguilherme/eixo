class TrackingCampaignPolicy < ApplicationPolicy
  def index?
    member?
  end

  def show?
    member?
  end

  def create?
    administrator?
  end

  def update?
    administrator?
  end

  def destroy?
    administrator?
  end

  private

  def member?
    administrator? || agent?
  end

  def administrator?
    @account_user.administrator?
  end

  def agent?
    @account_user.agent?
  end
end
