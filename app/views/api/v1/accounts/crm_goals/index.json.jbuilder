json.payload do
  json.array! @crm_goals do |crm_goal|
    json.partial! 'api/v1/models/crm_goal', formats: [:json], crm_goal: crm_goal
  end
end
