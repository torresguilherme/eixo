# Keeps the history of the fields that decide money: amount, kind, status, payment date,
# due date, account, deal and contact. Each change records the values before and after and
# who made it, so a receipt that is edited or deleted can always be traced.
module FinanceTransactionHistory
  extend ActiveSupport::Concern

  TRACKED_FIELDS = %w[amount kind status paid_at due_date finance_account_id deal_id contact_id description].freeze

  included do
    after_create_commit -> { record_change('created', created_snapshot) }
    after_update_commit -> { record_change('updated', updated_snapshot) }
    # A cascade (the whole account being deleted) takes the history with it.
    after_destroy_commit -> { record_change('destroyed', destroyed_snapshot) unless destroyed_by_association }
  end

  private

  def record_change(action, fields)
    return if fields.empty?

    FinanceTransactionChange.create!(
      account_id: account_id, finance_transaction_id: id, user_id: Current.user&.id,
      action: action, changed_fields: fields
    )
  end

  def created_snapshot
    TRACKED_FIELDS.index_with { |field| [nil, history_value(self[field])] }.reject { |_field, (_old, new)| new.nil? }
  end

  def updated_snapshot
    saved_changes.slice(*TRACKED_FIELDS).transform_values { |values| values.map { |value| history_value(value) } }
  end

  def destroyed_snapshot
    TRACKED_FIELDS.index_with { |field| [history_value(self[field]), nil] }.reject { |_field, (old, _new)| old.nil? }
  end

  # Decimals keep their exact digits ("1500.5" stays 1500.50 to two places).
  def history_value(value)
    case value
    when BigDecimal then format('%.2f', value)
    when Time, ActiveSupport::TimeWithZone, Date then value.iso8601
    else value
    end
  end
end
