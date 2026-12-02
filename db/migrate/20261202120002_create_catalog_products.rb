class CreateCatalogProducts < ActiveRecord::Migration[8.0]
  def change
    create_table :catalog_products do |t|
      t.references :account, null: false
      t.references :catalog_category
      t.references :catalog_supplier
      t.string :name, null: false
      t.string :sku
      t.text :description
      t.integer :product_type, null: false, default: 0
      t.string :unit, null: false, default: 'unit'
      t.decimal :price, precision: 14, scale: 2, null: false, default: 0
      t.decimal :cost, precision: 14, scale: 2, null: false, default: 0
      t.boolean :track_inventory, null: false, default: true
      t.decimal :stock_quantity, precision: 14, scale: 3, null: false, default: 0
      t.decimal :minimum_stock, precision: 14, scale: 3, null: false, default: 0
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :catalog_products, [:account_id, :name]
    add_index :catalog_products, [:account_id, :sku]
    add_index :catalog_products, [:account_id, :product_type]
    add_index :catalog_products, [:account_id, :active]
  end
end
