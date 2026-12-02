class CreateCatalogProductComponents < ActiveRecord::Migration[8.0]
  def change
    create_table :catalog_product_components do |t|
      t.references :account, null: false
      t.references :parent_product, null: false
      t.references :component_product, null: false
      t.decimal :quantity, precision: 14, scale: 3, null: false, default: 1

      t.timestamps
    end

    add_index :catalog_product_components, [:parent_product_id, :component_product_id],
              unique: true, name: 'index_catalog_components_on_parent_and_component'
    add_index :catalog_product_components, [:account_id, :parent_product_id]
  end
end
