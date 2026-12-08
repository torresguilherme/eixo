m = Message.find(101)
puts "RESULT before status=#{m.status}"
token = m.inbox.channel.provider_config['webhook_token']
inst = m.inbox.channel.provider_config['instance_name']
url = "http://localhost:3000/webhooks/evolution/#{inst}?webhook_token=#{token}"
body = { event: 'messages.update', instance: inst, data: { keyId: m.source_id, fromMe: true, status: 'READ' } }
r = HTTParty.post(url, headers: { 'Content-Type' => 'application/json' }, body: body.to_json)
puts "RESULT webhook code=#{r.code}"
