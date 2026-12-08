a = Account.find(1)
ib = Inbox.find(180)
ch = ib.channel
puts "RESULT account=#{a.name} locale=#{a.locale}"
puts "RESULT inbox=#{ib.name} channel_type=#{ib.channel_type}"
puts "RESULT channel csat_config=#{ch.respond_to?(:csat_config) ? ch.csat_config.inspect : 'n/a'}"
puts "RESULT channel csat_enabled=#{ch.respond_to?(:csat_config) ? ch.csat_config&.dig('enabled') : 'n/a'}"
puts "RESULT conversation_csat=#{Conversation.find(76).csat_survey_response.inspect}"
puts "RESULT features=#{a.features.inspect}"
