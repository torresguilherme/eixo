l = TrackingLink.find_by(name: 'Link E2E 2')
puts "RESULT link2 id=#{l&.id} slug=#{l&.slug} investment=#{l&.investment} whatsapp=#{l&.whatsapp_number} source=#{l&.source} active=#{l&.active}"
puts "RESULT links_total=#{TrackingLink.count}"
