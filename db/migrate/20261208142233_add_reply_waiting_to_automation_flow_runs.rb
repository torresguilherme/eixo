class AddReplyWaitingToAutomationFlowRuns < ActiveRecord::Migration[8.0]
  # An `ask` step parks a run on the id of the question it sent, so the answer that updates
  # that message can find the run. `variables` holds answers captured into flow variables
  # (the ones not written to the contact or deal), for later steps to read.
  def change
    add_column :automation_flow_runs, :awaiting_message_id, :bigint
    add_column :automation_flow_runs, :variables, :jsonb, null: false, default: {}

    add_index :automation_flow_runs, :awaiting_message_id
  end
end
