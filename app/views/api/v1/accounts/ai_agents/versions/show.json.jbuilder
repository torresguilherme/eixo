json.payload do
  json.id @version.id
  json.number @version.number
  json.status @version.status
  json.note @version.note
  json.published_at @version.published_at&.to_i
  json.published_by @version.published_by&.available_name
  json.config @version.config
  json.changes AiAgents::VersionDiff.new(@previous&.config, @version.config).changes
end
