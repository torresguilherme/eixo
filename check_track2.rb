l = TrackingLink.find_by(name: 'Link E2E WhatsApp')
puts "RESULT link id=#{l&.id} slug=#{l&.slug} attrs=#{l&.attributes.slice('name','slug','target_url','whatsapp_number','message','active','utm_source','utm_campaign').inspect}"
puts "RESULT link_cols=#{TrackingLink.column_names.inspect}"
puts "RESULT clicks_before=#{TrackingClick.count} touchpoints=#{TrackingTouchpoint.count}"
c = TrackingCampaign.find_by(name: 'Campanha E2E')
puts "RESULT campaign=#{c&.id} provider=#{c&.provider} budget=#{c&.budget} spend=#{c&.spend} status=#{c&.status}"
