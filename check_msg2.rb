msgs = Message.where("content LIKE ?", "%Segue a proposta%").order(id: :desc).limit(5)
msgs.each do |m|
  puts "RESULT id=#{m.id} conv=#{m.conversation_id} type=#{m.message_type} status=#{m.status} source=#{m.source_id.inspect} content=#{m.content.to_s[0,50].inspect}"
end
puts "RESULT count=#{msgs.size}"
c = Conversation.find_by(display_id: 18, account_id: 1)
puts "RESULT conv_display18=#{c&.id} contact=#{c&.contact_id}"
puts "RESULT conv76_display=#{Conversation.find(76).display_id}"
