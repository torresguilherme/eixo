json.payload do
  json.partial! 'api/v1/models/ai_agent', formats: [:json], ai_agent: @ai_agent
end
