r = CopilotRun.order(id: :desc).first
puts "run #{r.id} class=#{r.class} status=#{r.status} attrs_keys=#{r.attributes.keys.join(',')}"
puts "run inspect=#{r.attributes.except('created_at','updated_at').inspect[0,900]}"
puts "tool_calls=#{r.respond_to?(:tool_calls) ? r.tool_calls.count : 'n/a'}"
r.tool_calls.order(:id).each { |tc| puts "  tc #{tc.id} name=#{tc.name} status=#{tc.status} args=#{tc.arguments.inspect[0,120]} result=#{tc.result.to_s[0,200]}" } if r.respond_to?(:tool_calls)
puts "messages:"
r.copilot_thread.copilot_messages.order(:id).each { |m| puts "  #{m.id} type=#{m.message_type} #{m.message.inspect[0,220]}" }
