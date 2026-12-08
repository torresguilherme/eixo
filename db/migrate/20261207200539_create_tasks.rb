class CreateTasks < ActiveRecord::Migration[8.0]
  def change
    create_table :tasks do |t|
      t.references :account, null: false
      t.references :deal
      t.references :conversation
      t.references :assignee
      t.references :created_by
      t.references :automation_rule
      t.string :title, null: false
      t.text :notes
      t.datetime :due_at
      t.integer :status, null: false, default: 0
      t.datetime :completed_at

      t.timestamps
    end

    add_index :tasks, [:account_id, :status]
    add_index :tasks, [:account_id, :assignee_id, :status]
    add_index :tasks, [:account_id, :due_at]
  end
end
