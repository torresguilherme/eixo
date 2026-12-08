c = Channel::Whatsapp.where(provider: 'evolution').order(id: :desc).first
puts "channel_id=#{c.id} inbox_id=#{c.inbox.id} name=#{c.inbox.name}"
puts "phone_number=#{c.phone_number.inspect}"
puts "connection_state=#{c.provider_config['connection_state']} instance=#{c.provider_config['instance_name']}"
