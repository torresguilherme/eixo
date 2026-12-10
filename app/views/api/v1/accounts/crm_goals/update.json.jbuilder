json.payload do
  json.partial! 'api/v1/models/crm_goal', formats: [:json], crm_goal: @crm_goal
end
