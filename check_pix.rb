c = PixCharge.find(3)
puts "RESULT pix3 status=#{c.status} brcode=#{c.br_code.to_s.slice(0,60)}"
puts "RESULT attrs=#{c.attributes.keys.inspect}"
puts "RESULT public=#{c.try(:public_token) || c.try(:token) || 'n/a'}"
