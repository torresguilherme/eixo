Llm::Config.initialize!
model = 'deepseek-ai/DeepSeek-V4.1-Flash'

class ProbeTool < RubyLLM::Tool
  def self.name
    'probe_lookup'
  end
  description 'Return the number of conversation records for a given day.'
  parameters type: 'object', additionalProperties: false,
             properties: { day: { type: 'string', description: 'ISO date' } },
             required: ['day']
  def execute(day:)
    { day: day, total: 42 }
  end
end

def run_case(model, with_format:)
  c = RubyLLM.chat(model: model, provider: :openai, assume_model_exists: true)
  c.with_provider_options(response_format: { type: 'json_object' }) if with_format
  c.with_instructions('You are Copilot. To count records you must call probe_lookup. Then return only a JSON object with keys reasoning, content, reply_suggestion.')
  c.with_tools(ProbeTool.new)
  c.with_tool_options(calls: :one, concurrency: false)
  c.add_message(role: :user, content: 'Quantas conversas temos hoje? Today is 2026-12-02.')
  begin
    r = c.ask
    puts "format=#{with_format} final=#{r.content.to_s[0,160].inspect}"
  rescue => e
    puts "format=#{with_format} error=#{e.class}: #{e.message}"
  end
  c.messages.each do |m|
    tc = m.respond_to?(:tool_calls) && m.tool_calls ? m.tool_calls.map { |t| t.name } : []
    puts "   role=#{m.role} tool_calls=#{tc.inspect} content=#{m.content.to_s[0,110].inspect}"
  end
end

puts "===== with response_format json_object ====="
run_case(model, with_format: true)
puts
puts "===== without response_format ====="
run_case(model, with_format: false)
