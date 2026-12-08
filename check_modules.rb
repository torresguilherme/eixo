puts "RESULT CRM deal=#{Deal.find_by(name: 'Deal E2E WhatsApp')&.id} total=#{Deal.count}"
puts "RESULT Catalog product=#{CatalogProduct.find_by(name: 'Produto E2E WhatsApp')&.id} total=#{CatalogProduct.count}"
puts "RESULT Tracking link=#{TrackingLink.find_by(name: 'Link E2E WhatsApp')&.id} total=#{TrackingLink.count}"
puts "RESULT Proposal=#{Proposal.find_by(title: 'Proposta E2E WhatsApp')&.id} total=#{Proposal.count}"
p = PixCharge.order(:id).last
puts "RESULT Pix last id=#{p&.id} amount=#{p&.amount} txid=#{p&.txid} total=#{PixCharge.count}"
fa = FinanceAccount.find_by(name: 'Conta E2E WhatsApp')
puts "RESULT Finance account=#{fa&.id} balance=#{fa&.balance} total=#{FinanceAccount.count}"
ce = CalendarEvent.find_by(title: 'Visita técnica E2E')
puts "RESULT Calendar event=#{ce&.id} starts=#{ce&.starts_at} ends=#{ce&.ends_at} total=#{CalendarEvent.count}"
