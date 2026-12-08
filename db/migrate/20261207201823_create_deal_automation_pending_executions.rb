class CreateDealAutomationPendingExecutions < ActiveRecord::Migration[8.0]
  def change
    create_table :deal_automation_pending_executions do |t|
      t.references :account, null: false
      t.references :automation_rule, null: false
      t.references :deal, null: false
      t.string :episode_key, null: false
      t.datetime :due_at, null: false
      t.integer :status, null: false, default: 0
      t.string :skip_reason

      t.timestamps
    end

    add_index :deal_automation_pending_executions, [:status, :due_at],
              name: 'index_deal_pending_executions_on_status_and_due_at'
    add_index :deal_automation_pending_executions, [:status, :updated_at],
              name: 'index_deal_pending_executions_on_status_and_updated_at'
    add_index :deal_automation_pending_executions, [:automation_rule_id, :deal_id, :episode_key],
              unique: true, name: 'uniq_deal_pending_execution_episode'
  end
end
