dc = DealConversation.last
puts "RESULT deal_conversations=#{DealConversation.count} last=#{dc&.attributes.slice('deal_id','conversation_id').inspect}"
c = Conversation.find(76)
puts "RESULT conv76 id=#{c.id} display_id=#{c.display_id} contact=#{c.contact.name} deal=#{c.deals.first&.name}"
