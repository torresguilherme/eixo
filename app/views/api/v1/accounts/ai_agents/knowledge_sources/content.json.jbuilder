json.payload do
  json.chunks do
    json.array! @chunks do |chunk|
      json.id chunk.id
      json.kind chunk.kind
      json.position chunk.position
      json.data chunk.data
    end
  end
  json.total @chunks.size
end
