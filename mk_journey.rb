c = Contact.find(88)
tp = Tracking::AttributionService.new(c).attribute_manually(source: 'meta_ads', medium: 'cpc', campaign: 'Campanha E2E')
puts "RESULT touchpoint=#{tp&.id} source=#{tp&.source} medium=#{tp&.medium} campaign=#{tp&.campaign} quality=#{tp&.quality} provenance=#{tp&.provenance} occurred=#{tp&.occurred_at&.iso8601}"
puts "RESULT origin=#{c.reload.additional_attributes.slice('origin_source','origin_medium','origin_campaign','origin_ref').inspect}"
puts "RESULT touchpoints_total=#{TrackingTouchpoint.count}"
