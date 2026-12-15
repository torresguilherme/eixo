json.id automation_flow.id
json.account_id automation_flow.account_id
json.name automation_flow.name
json.description automation_flow.description
json.event_name automation_flow.event_name
json.conditions automation_flow.conditions
json.active automation_flow.active
json.stop_on_agent_reply automation_flow.stop_on_agent_reply
json.active_hours automation_flow.active_hours
json.inbox_ids automation_flow.automation_flow_inboxes.map(&:inbox_id)
json.created_at automation_flow.created_at.to_i
json.updated_at automation_flow.updated_at.to_i

json.steps automation_flow.steps.order(:position) do |step|
  json.id step.id
  json.position step.position
  json.kind step.kind
  json.payload step.payload
  json.position_x step.position_x
  json.position_y step.position_y
end
