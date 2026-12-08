l = TrackingLink.find_by(name: 'Link E2E WhatsApp')
puts "RESULT link_clicks_count=#{l&.tracking_clicks_count} clicks_table=#{TrackingClick.where(tracking_link_id: l&.id).count}"
click = TrackingClick.where(tracking_link_id: l&.id).order(:id).last
puts "RESULT click=#{click&.attributes.slice('id','tracking_link_id','tracking_campaign_id','utm_source','utm_campaign','created_at').inspect}"
puts "RESULT touchpoints=#{TrackingTouchpoint.count}"
tp = TrackingTouchpoint.order(:id).last
puts "RESULT touchpoint=#{tp&.attributes.slice('id','contact_id','tracking_link_id','tracking_campaign_id','touchpoint_type','occurred_at').inspect}"
