class PixChargePolicy < ApplicationPolicy
  def index?
    member?
  end

  def show?
    member?
  end

  def create?
    member?
  end

  alias active_for_proposal? show?
  alias create_for_proposal? create?

  def update?
    member?
  end

  def destroy?
    @account_user.administrator?
  end

  # The account-level Pix receiver and the webhook signing secret are
  # administrators-only: members can read the receiver (to know where the
  # money goes) but only administrators may change where payments land or read
  # the secret used to authenticate confirmation webhooks.
  def receiver?
    member?
  end

  def update_receiver?
    @account_user.administrator?
  end

  def webhook?
    @account_user.administrator?
  end

  def rotate_webhook?
    @account_user.administrator?
  end

  private

  def member?
    @account_user.administrator? || @account_user.agent?
  end
end
