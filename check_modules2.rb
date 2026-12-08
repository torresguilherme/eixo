puts "RESULT FinanceAccount cols=#{FinanceAccount.column_names.inspect}"
fa = FinanceAccount.find_by(name: 'Conta E2E WhatsApp')
puts "RESULT Finance account=#{fa&.id} attrs=#{fa&.attributes.slice('name','currency','initial_balance','account_type').inspect} total=#{FinanceAccount.count}"
ce = CalendarEvent.find_by(title: 'Visita técnica E2E')
puts "RESULT Calendar cols=#{CalendarEvent.column_names.inspect}"
puts "RESULT Calendar event=#{ce&.id} attrs=#{ce&.attributes.slice('title','starts_at','ends_at','location').inspect} total=#{CalendarEvent.count}"
