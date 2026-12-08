r = CopilotRun.order(id: :desc).first
puts "run #{r.id} status=#{r.status} attempts=#{r.attempts} error=#{r.respond_to?(:error) ? r.error.inspect : 'n/a'}"
m = CopilotThread.order(id: :desc).first&.copilot_messages&.order(id: :desc)&.first
puts "last_msg type=#{m&.message_type} content=#{m&.message&.dig('content').to_s[0,200].inspect}"
