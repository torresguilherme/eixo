require 'base64'
m = Message.find(99)
ch = m.conversation.inbox.channel
a = m.attachments.first
cfg = ch.provider_config
base = cfg['api_url'].to_s.chomp('/')
inst = cfg['instance_name']
headers = { 'apikey' => cfg['api_key'], 'Content-Type' => 'application/json' }
bytes = a.file.download
ct = a.file.content_type.to_s
data_uri = "data:#{ct};base64,#{Base64.strict_encode64(bytes)}"
body = { number: m.conversation.contact.phone_number.to_s.gsub(/\D/, ''), mediatype: 'image', media: data_uri, fileName: a.file.filename.to_s }
r = HTTParty.post("#{base}/message/sendMedia/#{inst}", headers: headers, body: body.to_json)
puts "RESULT ct=#{ct} bytes=#{bytes.bytesize} b64len=#{data_uri.length}"
puts "RESULT code=#{r.code}"
puts "RESULT parsed=#{r.parsed_response.inspect[0,500]}"
