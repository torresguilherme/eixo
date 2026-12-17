json.payload do
  json.reply @result[:reply]
  json.handoff @result[:handoff]
  json.handoff_reason @result[:handoff_reason]
  json.memory @result[:memory]
  json.diagnostics @result[:diagnostics]
end
