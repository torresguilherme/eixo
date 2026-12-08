model = 'deepseek-ai/DeepSeek-V4.1-Flash'
puts "registry_find=#{begin; RubyLLM.models.find(model); 'found'; rescue RubyLLM::ModelNotFoundError; 'not-found'; rescue => e; "#{e.class}"; end}"
puts "temperature_for=#{begin; Llm::Models.temperature_for(model, 1.0).inspect; rescue => e; "#{e.class}: #{e.message}"; end}"
Llm::Config.initialize!
puts "endpoint=#{InstallationConfig.find_by(name: 'CAPTAIN_OPEN_AI_ENDPOINT')&.value}"
begin
  RubyLLM.chat(model: model)
  puts "plain_chat=OK"
rescue => e
  puts "plain_chat=#{e.class}: #{e.message}"
end
begin
  c = RubyLLM.chat(model: model, provider: :openai, assume_model_exists: true)
  r = c.ask('Responda apenas: ok')
  puts "custom_ask=OK #{r.content.to_s[0,80].inspect}"
rescue => e
  puts "custom_ask=#{e.class}: #{e.message}"
end
