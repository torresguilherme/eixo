puts "runs=#{CopilotRun.count}"
CopilotRun.order(id: :desc).limit(5).each do |r|
  puts "run #{r.id} type=#{r.type} status=#{r.status} attempts=#{r.attempts} error=#{r.respond_to?(:error) ? r.error.inspect : 'n/a'} thread=#{r.copilot_thread_id}"
end
puts "messages=#{CopilotMessage.count}"
CopilotMessage.order(id: :asc).limit(10).each do |m|
  puts "  msg #{m.id} type=#{m.message_type} status=#{m.message&.dig('status')} run_id=#{m.message&.dig('run_id')} content=#{m.message&.dig('content').to_s[0,50].inspect}"
end
