m = Message.find(107)
puts "RESULT after msg#107 deleted=#{m.deleted} content=#{m.content.inspect} atts=#{m.attachments.count} account_locale=#{m.inbox.account.locale}"
