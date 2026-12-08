m = Message.find(106)
puts "RESULT before msg#106 deleted=#{m.deleted} content=#{m.content.to_s[0,20].inspect} atts=#{m.attachments.count}"
cfg = m.inbox.channel.provider_config
url = "http://localhost:3000/webhooks/evolution/#{cfg['instance_name']}?webhook_token=#{cfg['webhook_token']}"
body = { event: 'messages.delete', instance: cfg['instance_name'], data: { keyId: m.source_id, fromMe: false, status: 'DELETED' } }
r = HTTParty.post(url, headers: { 'Content-Type' => 'application/json' }, body: body.to_json)
puts "RESULT webhook code=#{r.code}"
