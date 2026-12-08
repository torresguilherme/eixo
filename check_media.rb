c = Conversation.find(76)
c.messages.where(message_type: 'outgoing').order(id: :desc).limit(3).to_a.reverse.each do |m|
  atts = m.attachments.map { |a| "#{a.file_type}/#{a.file&.filename} #{a.file&.byte_size}B" }
  puts "RESULT msg##{m.id} status=#{m.status} content_type=#{m.content_type} content=#{m.content.to_s.gsub(/\s+/, ' ')[0,40].inspect} attachments=#{atts.inspect} source=#{m.source_id}"
end
