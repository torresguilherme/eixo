class FinanceTransactionPolicy < ApplicationPolicy
  def index?
    @account_user.finance_permission?(:finance_view)
  end

  alias show? index?
  alias summary? index?
  alias history? index?

  def export?
    @account_user.finance_permission?(:finance_export)
  end

  def create?
    @account_user.finance_permission?(:finance_manage)
  end

  # Whether this member edits entries at all; `save_changes?` decides about the edit itself.
  def update?
    %i[finance_manage finance_confirm finance_correct].any? { |name| @account_user.finance_permission?(name) }
  end

  alias destroy? create?

  def refund?
    @account_user.finance_permission?(:finance_correct)
  end

  # Records in Finance a Pix that the customer already paid.
  def reconcile?
    @account_user.finance_permission?(:finance_confirm)
  end

  # Asked with the new values assigned and not saved yet.
  def save_changes?
    record.permissions_to_save.all? { |name| @account_user.finance_permission?(name) }
  end
end
