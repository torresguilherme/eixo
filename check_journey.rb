c = Contact.find(88)
puts "RESULT contact88 account=#{c.account_id} name=#{c.name.inspect}"
tp = TrackingTouchpoint.find(1)
puts "RESULT tp1 account=#{tp.account_id} contact=#{tp.contact_id} occurred=#{tp.occurred_at}"
puts "RESULT tp_in_account1=#{TrackingTouchpoint.where(account_id: 1).count}"
j = Tracking::Journeys.new(Account.find(1)).as_json
puts "RESULT journeys_payload=#{j[:payload].inspect.slice(0,400)}"
