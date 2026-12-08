require 'base64'
m = Message.find(99)
ch = m.conversation.inbox.channel
a = m.attachments.first
cfg = ch.provider_config
base = cfg['api_url'].to_s.chomp('/')
inst = cfg['instance_name']
headers = { 'apikey' => cfg['api_key'], 'Content-Type' => 'application/json' }
bytes = a.file.download
raw = Base64.strict_encode64(bytes)
body = { number: m.conversation.contact.phone_number.to_s.gsub(/\D/, ''), mediatype: 'image', media: raw, fileName: a.file.filename.to_s, mimetype: 'image/png' }
r = HTTParty.post("#{base}/message/sendMedia/#{inst}", headers: headers, body: body.to_json)
puts "RESULT raw code=#{r.code}"
puts "RESULT raw parsed=#{r.parsed_response.inspect[0,500]}"
