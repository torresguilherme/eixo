Llm::Config.initialize!
model = 'deepseek-ai/DeepSeek-V4.1-Flash'
def make_chat(model)
  RubyLLM.chat(model: model, provider: :openai, assume_model_exists: true)
end

puts "===== response_format json_object ====="
begin
  c = make_chat(model)
  c.with_provider_options(response_format: { type: 'json_object' })
  c.with_instructions('Return only a JSON object with keys: reasoning (string), content (string), reply_suggestion (boolean).')
  c.add_message(role: :user, content: 'Diga ola em portugues.')
  r = c.ask
  puts "content=#{r.content.inspect}"
  puts "raw=#{r.respond_to?(:raw) ? r.raw.inspect[0,400] : 'n/a'}"
rescue => e
  puts "error=#{e.class}: #{e.message}"
end

puts
puts "===== no response_format ====="
begin
  c = make_chat(model)
  c.with_instructions('Return only a JSON object with keys: reasoning, content, reply_suggestion. content is your answer in Markdown.')
  c.add_message(role: :user, content: 'Diga ola em portugues.')
  r = c.ask
  puts "content=#{r.content.inspect}"
rescue => e
  puts "error=#{e.class}: #{e.message}"
end
