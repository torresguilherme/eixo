c = Conversation.find(76)
c.messages.order(id: :asc).last(6).each do |m|
  puts "RESULT msg##{m.id} type=#{m.message_type} incoming=#{m.incoming?} content=#{m.content.to_s.gsub(/\s+/, ' ')[0,55].inspect} status=#{m.status} source=#{m.source_id}"
end
puts "RESULT last_provider_error=#{c.channel.provider_config['last_provider_error'].inspect || 'none'}"
