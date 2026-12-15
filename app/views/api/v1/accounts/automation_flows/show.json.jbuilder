json.payload do
  json.partial! 'api/v1/models/automation_flow', formats: [:json], automation_flow: @automation_flow
end
