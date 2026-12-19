json.payload do
  if @draft
    json.number @draft.number
    json.revision @draft.revision
    json.config @draft.config
    json.updated_at @draft.updated_at.to_i
    json.changes AiAgents::VersionDiff.new(@published&.config, @draft.config).changes
  else
    json.nil!
  end
end
json.meta do
  json.revision (@draft || @published)&.revision.to_s
  json.published_number @published&.number
end
