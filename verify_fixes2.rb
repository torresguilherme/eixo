z = Message.find(108)
puts "RESULT #108 after deleted=#{z.deleted.inspect} content=#{z.content.inspect} atts=#{z.attachments.count}"
