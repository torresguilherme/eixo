class CreateCatalogStockMovements < ActiveRecord::Migration[8.0]
  def change
    create_table :catalog_stock_movements do |t|
      t.references :account, null: false
      t.references :catalog_product, null: false
      t.references :catalog_product_variant
      t.references :user
      t.integer :movement_type, null: false, default: 0
      t.decimal :quantity, precision: 14, scale: 3, null: false, default: 0
      t.decimal :unit_cost, precision: 14, scale: 2, null: false, default: 0
      t.string :reason
      t.string :reference
      t.datetime :occurred_at, null: false

      t.timestamps
    end

    add_index :catalog_stock_movements, [:account_id, :catalog_product_id]
    add_index :catalog_stock_movements, [:account_id, :movement_type]
    add_index :catalog_stock_movements, [:account_id, :occurred_at]
  end
end
