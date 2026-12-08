I18n.with_locale(:pt_BR) do
  acct = Account.find(1)
  p = acct.pix_charges.new(amount: 350, pix_key: 'qa@acme.inc', receiver_name: 'Aurora Ambientes LTDA', receiver_city: 'SAO PAULO', txid: 'E2E-WA-1')
  p.valid?
  puts "RESULT pt full_messages=#{p.errors.full_messages.inspect}"
  p2 = acct.pix_charges.new(amount: 350, pix_key: 'qa@acme.inc', receiver_name: 'Aurora Ambientes LTDA', receiver_city: 'CidadeMuitoLongaAqui', txid: 'AB123')
  p2.valid?
  puts "RESULT pt city_full=#{p2.errors.full_messages.inspect}"
  puts "RESULT pt record_invalid=#{I18n.t('activerecord.errors.messages.record_invalid', errors: 'X', default: 'NO_KEY')}"
  puts "RESULT pt errors.messages.invalid=#{I18n.t('errors.messages.invalid', default: 'NO_KEY')}"
  puts "RESULT pt activerecord.errors.messages.invalid=#{I18n.t('activerecord.errors.messages.invalid', default: 'NO_KEY')}"
  puts "RESULT pt too_long=#{I18n.t('errors.messages.too_long', count: 15, default: 'NO_KEY')}"
end
