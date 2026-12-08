class AddActiveHoursToAutomationFlows < ActiveRecord::Migration[8.0]
  # The activation window a flow only fires inside, in the account's time zone. Stored as
  # JSONB so the window (days + start/end) travels with the flow; nil means always active.
  def change
    add_column :automation_flows, :active_hours, :jsonb
  end
end
