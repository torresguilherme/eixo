class AddSharingToCustomFilters < ActiveRecord::Migration[8.1]
  def change
    add_column :custom_filters, :shared, :boolean, default: false, null: false
    add_column :custom_filters, :lock_version, :integer, default: 0, null: false
  end
end
