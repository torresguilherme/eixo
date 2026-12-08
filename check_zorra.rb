puts "===== mensagens recentes (>=104) ====="
Message.where('id >= 104').order(:id).each do |m|
  atts = m.attachments.map { |a| "#{a.file_type}/#{a.file.filename}" }
  puts "RESULT msg##{m.id} conv=#{m.conversation_id} in=#{m.incoming?} type=#{m.message_type} deleted=#{m.deleted} status=#{m.status} content=#{m.content.to_s.gsub(/\s+/,' ')[0,40].inspect} atts=#{atts.inspect}"
end
puts "===== busca por 'zorra' ====="
Message.where("content ILIKE '%zorra%'").order(:id).each do |m|
  puts "RESULT zorra msg##{m.id} deleted=#{m.deleted} content=#{m.content.to_s.gsub(/\s+/,' ')[0,40].inspect}"
end
puts "===== host de URL dos anexos ====="
puts "RESULT default_url_options=#{Rails.application.routes.default_url_options.inspect}"
puts "RESULT FRONTEND_URL=#{ENV['FRONTEND_URL'].inspect} RAILS_ENV=#{Rails.env}"
a = Message.where('id >= 104').joins(:attachments).first&.attachments&.first
puts "RESULT sample data_url=#{a&.data_url}" if a
