# Salesbot: visual, ordered automation flows for the CRM (trigger, steps with waits,
# questions and if/else branches), the runs that walk them, and the inboxes a flow is
# bound to. One migration for what was built in several on the earlier CRM line.
class CreateAutomationFlows < ActiveRecord::Migration[8.0]
  def change
    create_flows
    create_steps
    create_runs
    create_flow_inboxes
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
      # The window (days + start/end, account time zone) a flow only starts inside.
      t.jsonb :active_hours
      # Like a sales bot, the flow stops for a conversation once an agent replies in it.
      t.boolean :stop_on_agent_reply, null: false, default: true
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
      # Where the step sits on the canvas, so a reopened flow keeps its layout.
      t.integer :position_x
      t.integer :position_y
      t.timestamps
    end

    add_index :automation_flow_steps, [:automation_flow_id, :position], unique: true
  end

  # A run is one flow moving through one conversation and/or deal. It persists where to
  # resume, so a wait or a question can park it and a job picks it up later.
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
      # The stack of if/else branches the run is inside.
      t.jsonb :branch_path, null: false, default: []
      # The question an `ask` step is waiting on, and the answers captured into variables.
      t.bigint :awaiting_message_id
      t.jsonb :variables, null: false, default: {}
      t.timestamps
    end

    add_index :automation_flow_runs, [:status, :resume_at]
    add_index :automation_flow_runs, :awaiting_message_id
  end

  # A flow with no rows here applies to every inbox of the account. Deleting an inbox or a
  # flow removes its bindings in the database.
  def create_flow_inboxes
    create_table :automation_flow_inboxes do |t|
      t.references :automation_flow, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :inbox, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.timestamps
    end

    add_index :automation_flow_inboxes, [:automation_flow_id, :inbox_id], unique: true
  end
end
