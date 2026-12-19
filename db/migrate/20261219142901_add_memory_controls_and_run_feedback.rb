class AddMemoryControlsAndRunFeedback < ActiveRecord::Migration[8.0]
  disable_ddl_transaction!

  def change
    add_column :ai_contact_memories, :history_after, :datetime
    add_column :ai_contact_memories, :disabled, :boolean, default: false, null: false
    add_column :ai_account_settings, :memory_retention_days, :integer, default: 365, null: false
    add_index :ai_contact_memories, [:updated_at, :id], algorithm: :concurrently
    add_index :ai_conversation_states, [:account_id, :contact_id], algorithm: :concurrently
    add_column :ai_agent_runs, :ai_agent_version_id, :bigint
    add_column :ai_agent_runs, :evidence, :jsonb, default: {}, null: false
    add_index :ai_agent_runs, [:account_id, :ai_agent_id, :id], algorithm: :concurrently
    add_index :ai_agent_runs, [:created_at, :id], algorithm: :concurrently

    create_table :ai_agent_run_reviews do |t|
      t.references :account, null: false, index: false
      t.references :ai_agent_run, null: false, index: false
      t.references :user, null: false, index: false
      t.string :rating, null: false
      t.text :note
      t.timestamps
      t.index [:ai_agent_run_id, :user_id], unique: true
    end
  end
end
