class AddPixChargeToFinanceTransactions < ActiveRecord::Migration[8.0]
  # A finance entry carries the Pix charge it was generated from, so marking a
  # charge as paid records the income exactly once. The unique index makes the
  # link safe against provider callbacks that retry concurrently.
  # A finance entry carries the Pix charge it was generated from, so marking a
  # charge as paid records the income exactly once. The unique index makes the
  # link safe against provider callbacks that retry concurrently.
  def change
    add_reference :finance_transactions, :pix_charge, null: true, index: { unique: true }
  end
end
