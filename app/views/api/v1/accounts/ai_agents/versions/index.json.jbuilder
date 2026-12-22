json.payload do
  json.array! @versions do |version|
    json.id version.id
    json.number version.number
    json.status version.status
    json.note version.note
    json.published_at version.published_at&.to_i
    json.published_by version.published_by&.available_name
  end
end
