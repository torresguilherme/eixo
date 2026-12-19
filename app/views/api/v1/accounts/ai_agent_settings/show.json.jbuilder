json.payload do
  json.memory_retention_days @setting.memory_retention_days
  json.paused @setting.paused?
  json.paused_at @setting.paused_at&.to_i
  json.paused_by @setting.paused_by&.available_name
end
