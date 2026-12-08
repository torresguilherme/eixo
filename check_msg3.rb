Message.where("content LIKE ?", "%Segue a cobrança Pix%").order(id: :desc).limit(3).each do |m|
  puts "RESULT id=#{m.id} conv=#{m.conversation_id} type=#{m.message_type} status=#{m.status} source=#{m.source_id.inspect}"
end
