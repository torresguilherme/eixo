json.payload do
  json.partial! 'api/v1/models/deal_conversation', formats: [:json], deal_conversation: @deal_conversation
end
