class CreateCatalogProductVariants < ActiveRecord::Migration[8.0]
  def change
    create_table :catalog_product_variants do |t|
      t.references :account, null: false
      t.references :catalog_product, null: false
      t.string :name, null: false
      t.string :sku
      t.decimal :price, precision: 14, scale: 2, null: false, default: 0
      t.decimal :cost, precision: 14, scale: 2, null: false, default: 0
      t.decimal :stock_quantity, precision: 14, scale: 3, null: false, default: 0
      t.integer :position, null: false, default: 0
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :catalog_product_variants, [:catalog_product_id, :position]
    add_index :catalog_product_variants, [:account_id, :sku]
  end
end
