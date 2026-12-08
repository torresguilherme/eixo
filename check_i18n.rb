I18n.locale = :pt_BR
c = PixCharge.new(amount: -1, pix_key: '', receiver_name: '', receiver_city: '', txid: 'bad-txid!')
c.valid?
puts "RESULT pix=#{c.errors.full_messages.inspect}"
p = Proposal.new(title: '', number: '', currency: 'us')
p.valid?
puts "RESULT proposal=#{p.errors.full_messages.inspect}"
