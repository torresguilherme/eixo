c = Conversation.find(76)
c.messages.where(message_type: 'outgoing').order(id: :desc).limit(4).to_a.sort_by(&:id).each do |m|
  atts = m.attachments.map { |a| "#{a.file_type}/#{a.file.filename}" }
  puts "RESULT msg##{m.id} status=#{m.status} source=#{m.source_id} err=#{m.external_error.to_s[0,40].inspect} content=#{m.content.to_s.gsub(/\s+/,' ')[0,28].inspect} atts=#{atts.inspect}"
end
