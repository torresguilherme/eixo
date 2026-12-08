class AddPositionToAutomationFlowSteps < ActiveRecord::Migration[8.0]
  # The canvas stores where each step sits so a reopened flow keeps the layout the user
  # built. Steps without a position (legacy flows, freshly added nodes) fall back to an
  # automatic layout on the client.
  def change
    add_column :automation_flow_steps, :position_x, :integer
    add_column :automation_flow_steps, :position_y, :integer
  end
end
