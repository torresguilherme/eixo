json.payload do
  json.array! @conflicts do |conflict|
    json.id conflict.id
    json.kind conflict.kind
    json.status conflict.status
    json.details conflict.details
    json.catalog_product do
      json.id conflict.catalog_product_id
      json.name conflict.catalog_product&.name
    end
    json.chunk do
      json.id conflict.ai_knowledge_chunk_id
      json.data conflict.ai_knowledge_chunk&.data
    end
    json.created_at conflict.created_at.to_i
  end
end
