json.payload do
  json.partial! 'api/v1/models/crm_task', formats: [:json], crm_task: @crm_task
end
