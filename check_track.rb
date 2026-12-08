l = TrackingLink.find_by(name: 'Link E2E WhatsApp')
puts "RESULT link id=#{l&.id} slug=#{l&.slug} dest=#{l&.destination_url} wa=#{l&.whatsapp_number} clicks=#{TrackingClick.where(tracking_link_id: l&.id).count}"
puts "RESULT link_cols=#{TrackingLink.column_names.inspect}"
c = TrackingCampaign.find_by(name: 'Campanha E2E')
puts "RESULT campaign=#{c&.id} provider=#{c&.provider} budget=#{c&.budget} spend=#{c&.spend} status=#{c&.status}"
puts "RESULT clicks_total=#{TrackingClick.count} touchpoints=#{TrackingTouchpoint.count}"
