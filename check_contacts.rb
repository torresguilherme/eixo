c = Conversation.find(76) rescue nil
puts "RESULT conv76 contact_id=#{c&.contact_id} contact=#{c&.contact&.name.inspect} phone=#{c&.contact&.phone_number.inspect}"
Contact.order(:id).limit(12).each do |ct|
  convs = ct.conversations.count
  msgs = Message.where(conversation_id: ct.conversations.select(:id)).count
  puts "RESULT contact id=#{ct.id} name=#{ct.name.inspect} phone=#{ct.phone_number.inspect} convs=#{convs} msgs=#{msgs}"
end
puts "RESULT touchpoints=#{TrackingTouchpoint.count} clicks=#{TrackingClick.count}"
TrackingClick.order(:id).each { |cl| puts "RESULT click id=#{cl.id} ref=#{cl.ref} contact=#{cl.contact_id.inspect} campaign=#{cl.tracking_campaign_id.inspect} account=#{cl.account_id}" }
