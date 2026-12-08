acct = Account.find(1)
p = acct.pix_charges.new(amount: 350, pix_key: 'qa@acme.inc', receiver_name: 'Aurora Ambientes LTDA', receiver_city: 'SAO PAULO', txid: 'E2E-WA-1')
valid = p.valid?
puts "RESULT valid=#{valid}"
puts "RESULT full_messages=#{p.errors.full_messages.inspect}"
p2 = acct.pix_charges.new(amount: 350, pix_key: 'qa@acme.inc', receiver_name: 'Aurora Ambientes LTDA', receiver_city: 'CidadeMuitoLongaAqui', txid: 'AB123')
p2.valid?
puts "RESULT city_full=#{p2.errors.full_messages.inspect}"
puts "RESULT i18n_locale=#{I18n.locale} default=#{I18n.default_locale} available=#{I18n.available_locales.include?(:pt_BR)}"
puts "RESULT record_invalid_key=#{I18n.t('activerecord.errors.messages.record_invalid', errors: 'X', default: 'NO_KEY')}"
puts "RESULT invalid_key=#{I18n.t('errors.messages.invalid', default: 'NO_KEY')}"
