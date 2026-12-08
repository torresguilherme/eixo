m = Message.find(104)
a = m.attachments.first
puts "RESULT msg#104 incoming=#{m.incoming?} content_type=#{m.content_type}"
puts "RESULT att file_type=#{a.file_type} content_type=#{a.file.content_type} filename=#{a.file.filename} size=#{a.file.byte_size}"
puts "RESULT meta=#{a.meta.inspect}"
puts "RESULT conv=#{m.conversation_id} contact=#{m.conversation.contact.name} phone=#{m.conversation.contact.phone_number}"
