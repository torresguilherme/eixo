class CreateHostedDemoNotices < ActiveRecord::Migration[8.1]
  def change
    create_table :hosted_demo_notices do |t|
      t.references :hosted_demo, null: false, index: false
      t.string :kind, null: false
      t.datetime :due_at, null: false
      t.datetime :attempted_at
      t.datetime :delivered_at
      t.integer :attempts, null: false, default: 0
      t.timestamps
      t.index [:hosted_demo_id, :kind], unique: true
      t.index :due_at, where: 'attempted_at IS NULL'
    end
  end
end
