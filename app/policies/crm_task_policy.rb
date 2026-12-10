# Everyone in the account sees and creates tasks. Changing or removing one is
# for administrators, its author and its assignee, so an agent cannot tick off
# or delete a colleague's follow-up.
class CrmTaskPolicy < ApplicationPolicy
  def index?
    member?
  end

  def create?
    member?
  end

  def update?
    administrator? || involved?
  end

  def destroy?
    administrator? || involved?
  end

  private

  def member?
    administrator? || @account_user.agent?
  end

  def administrator?
    @account_user.administrator?
  end

  def involved?
    return false unless record.is_a?(CrmTask)

    [record.created_by_id, record.assignee_id].include?(user.id)
  end
end
