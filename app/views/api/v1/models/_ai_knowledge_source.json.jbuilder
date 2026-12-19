json.id source.id
json.name source.name
json.kind source.kind
json.status source.status
json.failure_reason source.failure_reason
json.active source.active
json.discarded source.discarded_at.present?
json.expires_at source.expires_at&.to_i
json.byte_size source.byte_size
json.use_count source.use_count
json.created_at source.created_at.to_i
json.current_revision do
  revision = source.current_revision
  json.number revision.number if revision
  json.record_count revision.record_count if revision
  json.page_count revision.page_count if revision
  json.warnings Array(revision&.metadata&.dig('warnings')) if revision
end
json.conflicts do
  json.array! source.conflicts.open do |conflict|
    json.id conflict.id
    json.kind conflict.kind
    json.status conflict.status
  end
end
