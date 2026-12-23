# Keeps the history of the fields that decide money: amount, kind, status, payment date,
# due date, account, deal and contact. Each change records the values before and after, who
# made it and why, so a receipt that is edited, cancelled or deleted can always be traced.
# The line is written in the same database transaction as the change: one never exists
# without the other.
module FinanceTransactionHistory
  extend ActiveSupport::Concern

  TRACKED_FIELDS = %w[amount kind status paid_at due_date finance_account_id deal_id contact_id description reversal_of_id].freeze

  class_methods do
    # A deleted deal or contact leaves its entries without the link. Bulk update on purpose:
    # the money does not change, and a Pix receipt refuses edits made by hand.
    def unlink!(record, foreign_key)
      where(foreign_key => record.id).find_each { |entry| entry.relink!(foreign_key, nil, record.name) }
    end

    # Moves the entries of a merged contact to the one that stays.
    def relink_all!(foreign_key, from:, to:)
      where(foreign_key => from.id).find_each { |entry| entry.relink!(foreign_key, to.id, from.name) }
    end
  end

  included do
    after_create -> { record_change('created', created_snapshot) }
    after_update -> { record_change('updated', updated_snapshot) }
    after_destroy -> { record_change('destroyed', destroyed_snapshot) }
  end

  def relink!(foreign_key, new_id, previous_name)
    previous_id = self[foreign_key]
    transaction do
      self.class.where(id: id).update_all(:updated_at => Time.current, foreign_key => new_id) # rubocop:disable Rails/SkipsModelValidations
      reason_key = new_id ? 'record_merged' : 'record_deleted'
      record_change('updated', { foreign_key.to_s => [previous_id, new_id] },
                    reason: I18n.t("finance.transactions.#{reason_key}", name: previous_name.to_s.truncate(120)))
    end
  end

  private

  def record_change(action, fields, reason: change_reason.presence)
    # The history of a deleted account goes with it.
    return if fields.empty? || account.nil?

    FinanceTransactionChange.create!(
      account_id: account_id, finance_transaction_id: id, user_id: Current.user&.id,
      action: action, changed_fields: fields, reason: reason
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
