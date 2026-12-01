class CreateDealConversations < ActiveRecord::Migration[8.0]
  def change
    create_table :deal_conversations do |t|
      t.references :account, null: false
      t.references :deal, null: false
      t.references :conversation, null: false

      t.timestamps
    end

    add_index :deal_conversations, [:deal_id, :conversation_id], unique: true
  end
end
