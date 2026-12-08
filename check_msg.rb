Message.where(conversation_id: 76).order(id: :desc).limit(3).each do |m|
  puts "RESULT id=#{m.id} type=#{m.message_type} status=#{m.status} source=#{m.source_id.inspect} content=#{m.content.to_s[0,60].inspect}"
end
