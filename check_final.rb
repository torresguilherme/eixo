Message.where(id: [100,101,102,103]).order(:id).each do |m|
  puts "RESULT msg##{m.id} status=#{m.status} source=#{m.source_id.presence || '-'} err=#{m.external_error.to_s[0,30].inspect}"
end
