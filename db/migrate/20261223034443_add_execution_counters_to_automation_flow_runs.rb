class AddExecutionCountersToAutomationFlowRuns < ActiveRecord::Migration[8.1]
  # Totals for the whole run, across every pass. A run is resumed after each wait or
  # question, so a per-pass count alone never stops a flow that loops through a wait.
  def change
    add_column :automation_flow_runs, :steps_executed, :integer, null: false, default: 0
    add_column :automation_flow_runs, :messages_sent, :integer, null: false, default: 0
  end
end
