c = Conversation.find(76)
m = c.messages.where(message_type: 'outgoing').order(id: :desc).first
puts "RESULT msg##{m.id} status=#{m.status} source=#{m.source_id} ext_err=#{m.external_error.to_s[0,120].inspect}"
