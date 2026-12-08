Llm::Config.initialize!
model = 'deepseek-ai/DeepSeek-V4.1-Flash'
cnt = 0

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
  r = c.ask
  raw = (r.respond_to?(:raw) && r.raw) ? r.raw : nil
  req = raw&.env&.request_body
  body = raw&.body
  puts "===== with_format=#{with_format} ====="
  puts "request_has_tools=#{req.to_s.include?('probe_lookup')}"
  puts "request_has_response_format=#{req.to_s.include?('json_object')}"
  puts "response_body=#{body.to_s[0,700]}"
  puts "tool_msg_count=#{c.messages.count { |m| m.respond_to?(:tool_calls) && m.tool_calls&.any? }}"
  puts "final=#{r.content.to_s[0,160].inspect}"
end

run_case(model, with_format: false)
puts
run_case(model, with_format: true)
