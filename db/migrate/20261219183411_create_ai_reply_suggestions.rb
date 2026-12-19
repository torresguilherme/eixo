class CreateAiReplySuggestions < ActiveRecord::Migration[8.1]
  def change
    create_table :ai_reply_suggestions do |t|
      t.references :account, null: false, index: false
      t.references :conversation, null: false, index: false
      t.references :trigger_message, null: false, index: false
      t.references :ai_agent_version, null: false, index: false
      t.references :ai_agent_run, null: false, index: false
      t.string :status, null: false
      t.string :context_key, null: false
      t.text :content
      t.references :reviewed_by, index: false
      t.timestamps
      t.index [:account_id, :conversation_id, :id]
      t.index [:created_at, :id]
    end
    add_column :ai_agent_runs, :suggestion, :boolean, default: false, null: false
  end
end
