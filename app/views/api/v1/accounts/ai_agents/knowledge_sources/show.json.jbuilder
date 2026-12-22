json.payload do
  json.partial! 'api/v1/models/ai_knowledge_source', formats: [:json], source: @source
  json.revisions do
    json.array! @source.revisions.order(number: :desc) do |revision|
      json.number revision.number
      json.status revision.status
      json.failure_reason revision.failure_reason
      json.byte_size revision.byte_size
      json.created_at revision.created_at.to_i
    end
  end
end
