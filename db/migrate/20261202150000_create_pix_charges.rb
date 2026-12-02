class CreatePixCharges < ActiveRecord::Migration[8.0]
  def change
    create_table :pix_charges do |t|
      t.references :account, null: false
      t.references :contact
      t.references :deal
      t.references :proposal
      t.references :created_by
      t.string :description
      t.decimal :amount, precision: 14, scale: 2, null: false, default: 0
      t.integer :status, null: false, default: 0
      t.string :pix_key, null: false
      t.string :receiver_name, null: false
      t.string :receiver_city, null: false
      t.string :txid
      t.datetime :expires_at
      t.datetime :paid_at
      t.string :public_token

      t.timestamps
    end

    add_index :pix_charges, :public_token, unique: true
    add_index :pix_charges, [:account_id, :status]
    add_index :pix_charges, [:account_id, :txid], unique: true
  end
end
