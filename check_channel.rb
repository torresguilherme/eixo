c = Channel::Whatsapp.first
puts "id=#{c.id} provider=#{c.provider.inspect} phone=#{c.phone_number.inspect}"
puts "provider_config=#{c.provider_config.inspect}"
puts "inbox=#{c.inbox&.id} inbox_name=#{c.inbox&.name} inbox_status=#{c.inbox&.status}"
puts "evo_scope=#{Channel::Whatsapp.where(provider: 'evolution').count}"
begin
  puts "by_instance=#{Channel::Whatsapp.by_instance_name('chatwoot-1-fcd2abd9').count}"
rescue => e
  puts "by_instance_error=#{e.class}: #{e.message}"
end
