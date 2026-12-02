class CreateProposals < ActiveRecord::Migration[8.0]
  def change
    create_table :proposals do |t|
      t.references :account, null: false
      t.references :contact
      t.references :deal
      t.references :proposal_template
      t.references :created_by
      t.string :title, null: false
      t.string :number, null: false
      t.integer :status, null: false, default: 0
      t.string :currency
      t.date :valid_until
      t.integer :discount_type, null: false, default: 0
      t.decimal :discount_value, precision: 14, scale: 2, null: false, default: 0
      t.decimal :subtotal, precision: 14, scale: 2, null: false, default: 0
      t.decimal :total, precision: 14, scale: 2, null: false, default: 0
      t.string :public_token
      t.text :notes
      t.text :terms
      t.datetime :sent_at
      t.datetime :accepted_at
      t.datetime :rejected_at

      t.timestamps
    end

    add_index :proposals, [:account_id, :number], unique: true
    add_index :proposals, :public_token, unique: true
    add_index :proposals, [:account_id, :status]
    add_index :proposals, [:account_id, :contact_id]
  end
end
