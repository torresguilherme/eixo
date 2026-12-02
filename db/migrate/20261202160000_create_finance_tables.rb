class CreateFinanceTables < ActiveRecord::Migration[8.0]
  def change
    create_table :finance_accounts do |t|
      t.references :account, null: false
      t.references :created_by
      t.string :name, null: false
      t.integer :kind, null: false, default: 0
      t.string :currency
      t.decimal :opening_balance, precision: 14, scale: 2, null: false, default: 0
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :finance_accounts, [:account_id, :name], unique: true

    create_table :finance_categories do |t|
      t.references :account, null: false
      t.string :name, null: false
      t.integer :kind, null: false, default: 0
      t.string :color
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :finance_categories, [:account_id, :name], unique: true

    create_table :finance_transactions do |t|
      t.references :account, null: false
      t.references :finance_account, null: false
      t.references :finance_category
      t.references :contact
      t.references :deal
      t.references :created_by
      t.integer :kind, null: false, default: 0
      t.integer :status, null: false, default: 0
      t.decimal :amount, precision: 14, scale: 2, null: false, default: 0
      t.string :description
      t.text :notes
      t.date :due_date
      t.datetime :paid_at

      t.timestamps
    end

    add_index :finance_transactions, [:account_id, :status]
    add_index :finance_transactions, [:account_id, :due_date]
  end
end
