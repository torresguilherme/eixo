# Reliability base of the AI agent (P0):
#
# - ai_agent_runs: one row per answer attempt, keyed by the customer message it
#   answers, so a repeated job or webhook never answers twice. It also holds
#   the numbers (calls, tokens, latency, outcome) behind usage limits and
#   monitoring. No message text is stored here.
# - ai_conversation_states: what the agent knows about one conversation
#   (intent, what it asked, pending items, summary, loop counters).
# - ai_contact_memories: facts about one contact that outlive a conversation
#   (name, city...), each with source, date and confirmation status.
class CreateAiAgentMemoryAndRuns < ActiveRecord::Migration[7.1]
  def change
    create_runs
    create_conversation_states
    create_contact_memories
  end

  private

  def create_runs
    create_table :ai_agent_runs do |t|
      run_columns(t)
      t.timestamps
    end
    add_index :ai_agent_runs, %i[conversation_id trigger_message_id], unique: true, where: 'conversation_id IS NOT NULL',
                                                                      name: 'index_ai_agent_runs_on_trigger'
    add_index :ai_agent_runs, %i[account_id created_at]
    add_index :ai_agent_runs, %i[conversation_id created_at]
  end

  def run_columns(t) # rubocop:disable Metrics/MethodLength, Naming/MethodParameterName
    t.references :account, null: false, index: false
    t.references :inbox, index: false
    t.references :ai_agent, index: false
    t.references :conversation, index: false
    t.bigint :trigger_message_id
    t.boolean :sandbox, null: false, default: false
    t.string :status, null: false, default: 'running'
    t.string :outcome_reason
    t.string :claimed_by
    t.string :provider
    t.string :model
    t.string :channel_type
    t.integer :calls_count, null: false, default: 0
    t.integer :attempts, null: false, default: 0
    t.integer :regenerations, null: false, default: 0
    t.integer :input_tokens, null: false, default: 0
    t.integer :output_tokens, null: false, default: 0
    t.integer :latency_ms
    t.jsonb :guard_codes, null: false, default: []
    t.bigint :reply_message_id
    t.datetime :started_at
    t.datetime :finished_at
  end

  def create_conversation_states
    create_table :ai_conversation_states do |t|
      t.references :account, null: false, index: false
      t.references :conversation, null: false, index: { unique: true }
      t.references :contact, index: false
      t.jsonb :state, null: false, default: {}
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
  end

  def create_contact_memories
    create_table :ai_contact_memories do |t|
      t.references :account, null: false, index: false
      t.references :contact, null: false, index: { unique: true }
      t.jsonb :facts, null: false, default: {}
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
  end
end
