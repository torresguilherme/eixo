puts "threads=#{CopilotThread.count}"
CopilotThread.order(id: :desc).limit(3).each do |t|
  puts "thread #{t.id} assistant_id=#{t.assistant_id} account=#{t.account_id} msgs=#{t.copilot_messages.count}"
  t.copilot_messages.order(id: :asc).each do |m|
    puts "  msg #{m.id} type=#{m.message_type} status=#{m.message&.dig('status')} content=#{m.message&.dig('content').to_s[0,60].inspect}"
  end
end
