class CreateProposalItems < ActiveRecord::Migration[8.0]
  def change
    create_table :proposal_items do |t|
      t.references :account, null: false
      t.references :proposal, null: false
      t.references :catalog_product
      t.string :name, null: false
      t.text :description
      t.decimal :quantity, precision: 14, scale: 3, null: false, default: 1
      t.decimal :unit_price, precision: 14, scale: 2, null: false, default: 0
      t.decimal :discount, precision: 14, scale: 2, null: false, default: 0
      t.decimal :total, precision: 14, scale: 2, null: false, default: 0
      t.integer :position, null: false, default: 0

      t.timestamps
    end

    add_index :proposal_items, [:account_id, :proposal_id]
    add_index :proposal_items, [:proposal_id, :position]
  end
end
