json.payload do
  json.array! @sources do |source|
    json.partial! 'api/v1/models/ai_knowledge_source', formats: [:json], source: source
    json.included pinned_ids.include?(source.current_revision&.id)
  end
end
json.meta do
  json.pending_publish @pending
  json.limit AiAgents::Knowledge::Limits::MAX_SOURCES_PER_ACCOUNT
end
