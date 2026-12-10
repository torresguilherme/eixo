class CreateCrmTasks < ActiveRecord::Migration[8.0]
  # Follow-up work for a salesperson ("call back tomorrow"), tied to a deal, a
  # contact or a conversation. `reminded_at` records the due-time alert so the
  # scheduled job never alerts twice for the same task.
  def change
    create_table :crm_tasks do |t|
      t.references :account, null: false
      t.references :deal
      t.references :contact
      t.references :conversation
      t.references :assignee
      t.references :created_by
      t.string :title, null: false
      t.text :description
      t.datetime :due_at, null: false
      t.datetime :completed_at
      t.datetime :reminded_at

      t.timestamps
    end

    add_index :crm_tasks, [:account_id, :assignee_id, :completed_at]
    add_index :crm_tasks, [:account_id, :due_at]
    add_index :crm_tasks, [:due_at, :reminded_at], where: 'completed_at IS NULL', name: 'index_crm_tasks_pending_reminders'
  end
end
