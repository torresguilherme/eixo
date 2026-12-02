class CreateCatalogCategories < ActiveRecord::Migration[8.0]
  def change
    create_table :catalog_categories do |t|
      t.references :account, null: false
      t.string :name, null: false
      t.text :description
      t.integer :position, null: false, default: 0
      t.boolean :active, null: false, default: true
      t.integer :catalog_products_count, null: false, default: 0

      t.timestamps
    end

    add_index :catalog_categories, [:account_id, :name], unique: true
    add_index :catalog_categories, [:account_id, :position]
  end
end
