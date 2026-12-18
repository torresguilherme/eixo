json.payload do
  json.partial! 'api/v1/models/ai_agent_channel', formats: [:json], channel: @channel
end
