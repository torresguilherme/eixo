# What a member needs to save the values assigned to an entry now (see FinanceMember).
module FinanceTransactionPermissions
  extend ActiveSupport::Concern

  # Confirming a payment sets only these; anything else is an edit.
  CONFIRMATION_FIELDS = %w[status paid_at finance_account_id].freeze

  def permissions_to_save
    return [:finance_correct] if status_in_database == 'paid' || corrects_confirmed_entry?
    return [:finance_manage] unless paid? && will_save_change_to_status?

    only_confirms = persisted? && (changed - CONFIRMATION_FIELDS).empty?
    only_confirms ? [:finance_confirm] : %i[finance_confirm finance_manage]
  end
end
