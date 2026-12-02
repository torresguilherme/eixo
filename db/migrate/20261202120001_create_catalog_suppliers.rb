class CreateCatalogSuppliers < ActiveRecord::Migration[8.0]
  def change
    create_table :catalog_suppliers do |t|
      t.references :account, null: false
      t.string :name, null: false
      t.string :document
      t.string :email
      t.string :phone
      t.text :notes
      t.boolean :active, null: false, default: true
      t.integer :catalog_products_count, null: false, default: 0

      t.timestamps
    end

    add_index :catalog_suppliers, [:account_id, :name], unique: true
    add_index :catalog_suppliers, [:account_id, :active]
  end
end
