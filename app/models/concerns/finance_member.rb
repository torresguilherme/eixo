# What a member may do in Finance. Administrators may do everything; an agent
# starts with nothing and gets each permission from an administrator:
#
# finance_view     balances, entries of every salesperson, payables, indicators, history
# finance_manage   create and edit entries that are still planned
# finance_confirm  confirm that a planned entry was paid or received
# finance_correct  correct or cancel confirmed entries and register refunds
# finance_export   download the entries as CSV
#
# Every other permission needs to see the module, so it brings `finance_view` along.
# They are part of `AccountUser#permissions`, the list the dashboard already uses.
module FinanceMember
  extend ActiveSupport::Concern

  FINANCE_PERMISSIONS = %w[finance_view finance_manage finance_confirm finance_correct finance_export].freeze

  included do
    before_validation :normalize_finance_permissions
    validate :finance_permissions_must_be_known
  end

  def finance_permission?(name)
    administrator? || finance_permissions.include?(name.to_s)
  end

  private

  # An administrator already has everything; keeping the list would bring old
  # permissions back, unnoticed, if this person became an agent again.
  def normalize_finance_permissions
    list = administrator? ? [] : Array(finance_permissions).compact_blank.uniq
    list |= ['finance_view'] if list.any?
    self.finance_permissions = list.sort_by { |name| FINANCE_PERMISSIONS.index(name) || FINANCE_PERMISSIONS.size }
  end

  def finance_permissions_must_be_known
    errors.add(:finance_permissions, :inclusion) if (finance_permissions - FINANCE_PERMISSIONS).any?
  end
end
