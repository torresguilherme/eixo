json.payload do
  json.array! @automation_flows do |automation_flow|
    json.partial! 'api/v1/models/automation_flow', formats: [:json], automation_flow: automation_flow
  end
end
