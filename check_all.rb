c = Conversation.find(76)
puts "RESULT total=#{c.messages.count} max_id=#{c.messages.maximum(:id)}"
c.messages.order(id: :desc).limit(4).to_a.reverse.each do |m|
  puts "RESULT msg##{m.id} type=#{m.message_type} status=#{m.status} content=#{m.content.to_s.gsub(/\s+/,' ')[0,40].inspect}"
end
