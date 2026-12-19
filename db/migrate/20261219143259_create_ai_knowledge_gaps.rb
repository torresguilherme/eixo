class CreateAiKnowledgeGaps < ActiveRecord::Migration[8.0]
  def change
    create_table :ai_knowledge_gaps do |t|
      t.references :account, null: false, index: false
      t.references :ai_agent, null: false, index: false
      t.string :reason, null: false
      t.string :fingerprint, null: false
      t.string :product_name
      t.integer :occurrences, default: 0, null: false
      t.datetime :last_occurred_at, null: false
      t.jsonb :example_run_ids, default: [], null: false
      t.string :faq_question
      t.string :faq_answer_fingerprint
      t.timestamps
      t.index [:account_id, :ai_agent_id, :reason, :fingerprint], unique: true, name: 'index_ai_knowledge_gaps_on_group'
      t.index [:account_id, :ai_agent_id, :last_occurred_at], name: 'index_ai_knowledge_gaps_on_recent'
    end

    add_column :ai_agent_runs, :ai_knowledge_gap_id, :bigint
  end
end
