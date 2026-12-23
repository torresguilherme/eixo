# A finance entry's history: who created, changed or deleted it and what the money fields
# were before and after. Rows outlive the entry they describe (no foreign key to it), so a
# deleted receipt still leaves its trace.
class CreateFinanceTransactionChanges < ActiveRecord::Migration[7.1]
  def up
    create_table :finance_transaction_changes do |t|
      t.references :account, null: false, index: false
      t.bigint :finance_transaction_id, null: false
      t.references :user, null: true, index: false
      t.string :action, null: false
      t.jsonb :changed_fields, null: false, default: {}
      t.datetime :created_at, null: false
    end
    add_index :finance_transaction_changes, [:account_id, :finance_transaction_id, :created_at],
              name: 'index_finance_transaction_changes_on_entry'
  end

  # Going back a version means running the previous code on this schema, which it ignores.
  # Dropping the table would erase the financial history, so it only happens while empty.
  def down
    changes = Class.new(ActiveRecord::Base) { self.table_name = 'finance_transaction_changes' }
    raise ActiveRecord::IrreversibleMigration, 'finance_transaction_changes holds financial history' if changes.exists?

    drop_table :finance_transaction_changes
  end
end
