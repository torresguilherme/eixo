ch = Channel::Whatsapp.where(provider: 'evolution').order(id: :desc).first
if ch.nil?
  puts "no evolution channel"
else
  puts "channel id=#{ch.id} name=#{ch.name} provider=#{ch.provider} phone=#{ch.phone_number.inspect} inbox=#{ch.inbox_id}"
  puts "api_url=#{ch.provider_config['api_url']} instance=#{ch.provider_config['instance_name']} key_present=#{ch.provider_config['api_key'].present?}"
end
