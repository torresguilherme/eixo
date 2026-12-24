channels = ai_agent.channels.sort_by(&:id)
first_channel = channels.first
json.id ai_agent.id
# The first channel, for the beta.15 settings screen (one agent per inbox).
json.inbox_id first_channel&.inbox_id
json.inbox_name first_channel&.inbox&.name
json.channel_type first_channel&.inbox&.channel_type
json.channels channels do |channel|
  json.partial! 'api/v1/models/ai_agent_channel', formats: [:json], channel: channel
end
json.enabled ai_agent.enabled
json.name ai_agent.name
json.schedule ai_agent.schedule
json.business_description ai_agent.business_description
json.instructions ai_agent.instructions
json.handoff_message ai_agent.handoff_message
json.use_catalog ai_agent.use_catalog
json.settings do
  json.merge! ai_agent.profile
  json.business_type ai_agent.settings['business_type']
  json.tone ai_agent.tone
  json.reply_length ai_agent.reply_length
  json.use_emojis ai_agent.use_emojis?
  json.emoji_mode ai_agent.emoji_mode
  json.name_timing ai_agent.name_timing
  json.resume_after_close ai_agent.resume_after_close?
  json.rules ai_agent.rules
  json.faq ai_agent.faq
end
readiness = (@readiness ||= AiAgents::Readiness.new(ai_agent.account)).for(ai_agent)
json.readiness readiness
json.on_duty readiness[:blockers].empty? && readiness[:channels].first&.fetch(:state) == 'answering'
json.capabilities AiAgents::Capabilities.new(ai_agent).as_json
json.updated_at ai_agent.updated_at.to_i
