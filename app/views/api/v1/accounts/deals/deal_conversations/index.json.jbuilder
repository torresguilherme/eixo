json.payload do
  json.array! @deal_conversations do |deal_conversation|
    json.partial! 'api/v1/models/deal_conversation', formats: [:json], deal_conversation: deal_conversation
  end
end
