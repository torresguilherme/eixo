class IndexCustomFilterVisibility < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :custom_filters, [:account_id, :filter_type, :shared, :user_id],
              name: 'index_custom_filters_on_account_type_visibility', algorithm: :concurrently
  end
end
