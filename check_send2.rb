c = Conversation.find(76)
m = c.messages.where(message_type: 'outgoing').order(id: :desc).first
puts "RESULT outgoing msg##{m.id} status=#{m.status} source=#{m.source_id} content=#{m.content.to_s.gsub(/\s+/, ' ')[0,50].inspect}"
ch = c.inbox.channel
puts "RESULT channel=#{ch.class} id=#{ch.id} last_provider_error=#{ch.provider_config['last_provider_error'].inspect}"
puts "RESULT connection_state=#{ch.provider_config['connection_state']}"
