puts "RESULT default_url_options=#{Rails.application.routes.default_url_options.inspect}"
[104, 105].each do |mid|
  a = Message.find_by(id: mid)&.attachments&.first
  next unless a
  puts "RESULT msg##{mid} #{a.file_type} file_url=#{a.file_url.to_s[0,80]}"
end

z = Message.find(108)
puts "RESULT #108 before deleted=#{z.deleted.inspect} content=#{z.content.inspect}"
cfg = z.inbox.channel.provider_config
url = "http://localhost:3000/webhooks/evolution/#{cfg['instance_name']}?webhook_token=#{cfg['webhook_token']}"
body = { event: 'messages.delete', instance: cfg['instance_name'],
         data: { remoteJid: '219163809325243@lid', remoteJidAlt: '556185495829@s.whatsapp.net',
                 fromMe: false, id: z.source_id, participant: '', addressingMode: 'lid', status: 'DELETED' } }
r = HTTParty.post(url, headers: { 'Content-Type' => 'application/json' }, body: body.to_json)
puts "RESULT webhook code=#{r.code}"
