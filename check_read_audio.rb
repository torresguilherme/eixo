puts "===== outbound 101-103 (status deve ir a read) ====="
Message.where(id: [101,102,103]).order(:id).each do |m|
  puts "RESULT msg##{m.id} type=#{m.message_type} status=#{m.status} source=#{m.source_id.to_s[0,18]}"
end
puts "===== mensagens novas (>103) ====="
Message.where('id > 103').order(:id).each do |m|
  atts = m.attachments.map { |a| "#{a.file_type}/#{a.file.filename} #{a.file.byte_size}B" }
  puts "RESULT msg##{m.id} conv=#{m.conversation_id} type=#{m.message_type} incoming=#{m.incoming?} status=#{m.status} content=#{m.content.to_s.gsub(/\s+/,' ')[0,30].inspect} atts=#{atts.inspect}"
end
