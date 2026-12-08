class AddAccountIdCreatedAtIndexToDeals < ActiveRecord::Migration[8.0]
  disable_ddl_transaction!

  # The CRM metrics endpoint filters deals by created_at per account; this index
  # keeps that period filter from scanning every deal the account has.
  def change
    add_index :deals, [:account_id, :created_at], algorithm: :concurrently
  end
end
