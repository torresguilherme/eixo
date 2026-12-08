c = Channel::Whatsapp.where(provider: 'evolution').order(id: :desc).first
puts "channel_id=#{c.id} inbox_id=#{c.inbox.id} name=#{c.inbox.name} state=#{c.provider_config['connection_state']}"
