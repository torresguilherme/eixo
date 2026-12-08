class CreateAutomationFlows < ActiveRecord::Migration[8.0]
  def change
    create_flows
    create_steps
    create_runs
  end

  private

  def create_flows
    create_table :automation_flows do |t|
      t.references :account, null: false
      t.string :name, null: false
      t.string :description
      t.string :event_name, null: false
      t.jsonb :conditions, null: false, default: []
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :automation_flows, [:account_id, :active]
    add_index :automation_flows, [:account_id, :event_name]
  end

  def create_steps
    create_table :automation_flow_steps do |t|
      t.references :automation_flow, null: false
      t.integer :position, null: false
      t.string :kind, null: false
      t.jsonb :payload, null: false, default: {}

      t.timestamps
    end

    add_index :automation_flow_steps, [:automation_flow_id, :position], unique: true
  end

  # A run is one flow traversing one subject (conversation or deal). It persists the
  # next step to resume from, so a `wait` step can suspend and be picked up later.
  def create_runs
    create_table :automation_flow_runs do |t|
      t.references :account, null: false
      t.references :automation_flow, null: false
      t.references :conversation
      t.references :deal
      t.integer :next_position, null: false, default: 0
      t.string :status, null: false, default: 'running'
      t.string :skip_reason
      t.datetime :resume_at

      t.timestamps
    end

    add_index :automation_flow_runs, [:status, :resume_at]
  end
end
