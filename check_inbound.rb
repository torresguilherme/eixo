max = Message.maximum(:id)
puts "RESULT max_id=#{max}"
Message.where('id > 104').order(:id).each do |m|
  atts = m.attachments.map { |a| "#{a.file_type}/#{a.file.content_type}/#{a.file.filename} #{a.file.byte_size}B deleted=#{m.deleted}" }
  puts "RESULT msg##{m.id} incoming=#{m.incoming?} type=#{m.message_type} status=#{m.status} content=#{m.content.to_s.gsub(/\s+/,' ')[0,36].inspect} atts=#{atts.inspect}"
end
