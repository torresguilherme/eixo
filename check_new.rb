max = Message.maximum(:id)
puts "RESULT max_id=#{max}"
Message.where('id > 100').order(:id).each do |m|
  atts = m.attachments.map { |a| "#{a.file_type}/#{a.file.filename}" }
  puts "RESULT msg##{m.id} conv=#{m.conversation_id} type=#{m.message_type} status=#{m.status} source=#{m.source_id} err=#{m.external_error.to_s[0,40].inspect} content=#{m.content.to_s.gsub(/\s+/,' ')[0,28].inspect} atts=#{atts.inspect}"
end
