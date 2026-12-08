PixCharge.order(:id).last(4).each { |p| puts "RESULT pix id=#{p.id} amount=#{p.amount} txid=#{p.txid} city=#{p.receiver_city}" }
puts "RESULT total=#{PixCharge.count}"
