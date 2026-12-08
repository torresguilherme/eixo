# Salesbot flows are account-wide automation, so they follow the automation rule
# policy: administrators manage them, agents only read.
class AutomationFlowPolicy < ApplicationPolicy
  def index?
    administrator?
  end

  def show?
    administrator?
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

  def simulate?
    administrator?
  end

  private

  def administrator?
    @account_user.administrator?
  end
end
