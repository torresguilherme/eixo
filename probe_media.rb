m = Message.find(99)
ch = m.conversation.inbox.channel
a = m.attachments.first
cfg = ch.provider_config
base = cfg['api_url'].to_s.chomp('/')
inst = cfg['instance_name']
headers = { 'apikey' => cfg['api_key'], 'Content-Type' => 'application/json' }
body = { number: m.conversation.contact.phone_number.to_s.gsub(/\D/, ''), mediatype: 'image', media: a.download_url, fileName: a.file.filename.to_s }
puts "RESULT url=#{base}/message/sendMedia/#{inst}"
puts "RESULT body=#{body.except(:media).merge(media: body[:media][0,60] + '...').inspect}"
r = HTTParty.post("#{base}/message/sendMedia/#{inst}", headers: headers, body: body.to_json)
puts "RESULT code=#{r.code}"
puts "RESULT parsed_class=#{r.parsed_response.class}"
puts "RESULT parsed=#{r.parsed_response.inspect[0,600]}"
