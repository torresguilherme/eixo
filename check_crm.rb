d = Deal.find_by(name: 'Deal E2E WhatsApp')
if d
  puts "RESULT deal id=#{d.id} name=#{d.name} value=#{d.value} currency=#{d.currency} stage=#{d.pipeline_stage&.name} pipeline=#{d.pipeline&.name} contact=#{d.contact&.name} status=#{d.status}"
else
  puts "RESULT deal NOT FOUND"
end
puts "RESULT deal_counts=#{Deal.count} pipelines=#{Pipeline.count}"
puts "RESULT deal_conversations=#{DealConversation.count}"
