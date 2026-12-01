class CreateDealLossReasons < ActiveRecord::Migration[8.0]
  def change
    create_table :deal_loss_reasons do |t|
      t.references :account, null: false
      t.string :name, null: false
      t.integer :position, null: false, default: 0

      t.timestamps
    end

    add_index :deal_loss_reasons, [:account_id, :name], unique: true
  end
end
