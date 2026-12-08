c = Conversation.find(76)
c.messages.where(message_type: %w[incoming outgoing]).order(id: :asc).each do |m|
  puts "RESULT msg##{m.id} #{m.incoming? ? 'IN ' : 'OUT'} status=#{m.status} content=#{m.content.to_s.gsub(/\s+/, ' ')[0,40].inspect}"
end
