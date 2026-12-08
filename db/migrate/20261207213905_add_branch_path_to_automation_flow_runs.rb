class AddBranchPathToAutomationFlowRuns < ActiveRecord::Migration[7.1]
  def change
    # The stack of branch frames a run is currently inside, so a flow with if/else steps
    # can suspend on a wait that lives inside a branch and resume from the right place.
    # Each frame is { "step_position": <top-level index of the if>, "branch": "then"|"else" };
    # next_position tracks the index within the innermost list.
    add_column :automation_flow_runs, :branch_path, :jsonb, default: [], null: false
  end
end
