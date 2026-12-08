class CreateAutomationFlowInboxes < ActiveRecord::Migration[8.0]
  # Binds a Salesbot flow to the inboxes (channels) it may run on. A flow with no rows here
  # applies to the whole account, so existing flows keep firing everywhere.
  def change
    create_table :automation_flow_inboxes do |t|
      t.references :automation_flow, null: false, foreign_key: true, index: false
      t.references :inbox, null: false, foreign_key: true, index: false
      t.timestamps

      t.index %i[automation_flow_id inbox_id], unique: true
    end
  end
end
