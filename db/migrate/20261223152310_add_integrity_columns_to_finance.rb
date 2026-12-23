# Finance integrity: when an entry was first confirmed (so undoing it is always a traced
# correction), concurrent edits (lock_version), retried creations (idempotency_key), refunds
# (reversal_of_id), the reason given for a change, and who confirmed a Pix charge.
# Every column is nullable or has a constant default: old rows stay as they are and the
# previous version of the code keeps working on this schema.
# It runs in one transaction on purpose: if it is interrupted nothing is left behind and it
# can simply run again. The tables are small, so the indexes do not need to be concurrent.
class AddIntegrityColumnsToFinance < ActiveRecord::Migration[7.1]
  def change
    change_table :finance_transactions, bulk: true do |t|
      t.datetime :confirmed_at
      t.string :idempotency_key
      t.bigint :reversal_of_id
      t.integer :lock_version, null: false, default: 0
    end
    add_index :finance_transactions, [:account_id, :idempotency_key], unique: true, where: 'idempotency_key IS NOT NULL'
    add_index :finance_transactions, :reversal_of_id

    add_column :finance_transaction_changes, :reason, :string

    change_table :pix_charges, bulk: true do |t|
      t.string :confirmation_source
      t.string :end_to_end_id
    end
  end
end
