json.meta do
  json.api_key_configured @api_key_configured
  json.paused @paused
  json.provider @provider
end

json.payload do
  json.array! @ai_agents do |ai_agent|
    json.partial! 'api/v1/models/ai_agent', formats: [:json], ai_agent: ai_agent
  end
end
