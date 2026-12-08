c = Conversation.find(76)
c.messages.where(message_type: %w[incoming outgoing]).order(id: :desc).limit(4).to_a.reverse.each do |m|
  puts "RESULT msg##{m.id} #{m.incoming? ? 'IN ' : 'OUT'} status=#{m.status} source=#{m.source_id} content=#{m.content.to_s.gsub(/\s+/, ' ')[0,45].inspect}"
end
