m = Message.find(108)
puts "RESULT #108 source_id=#{m.source_id.inspect} content=#{m.content.inspect}"
Message.where('id >= 104').order(:id).each { |x| puts "RESULT msg##{x.id} source_id=#{x.source_id.inspect}" }
