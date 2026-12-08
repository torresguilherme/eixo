m = Message.find(106)
puts "RESULT after msg#106 deleted=#{m.deleted} content=#{m.content.to_s[0,30].inspect} atts=#{m.attachments.count}"
