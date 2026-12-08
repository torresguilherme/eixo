a = Account.find(1)
puts "captain_models=#{a.captain_models.inspect}"
%w[copilot_workflows assistant conversation_completion].each do |f|
  m = a.captain_models&.[](f)
  puts "#{f}: configured=#{m.inspect} valid=#{Llm::Models.valid_model_for?(f, m).inspect}"
  begin
    r = Llm::FeatureRouter.resolve(feature: f, account: a)
    puts "   resolve=#{r.inspect}"
  rescue => e
    puts "   resolve_error=#{e.class}: #{e.message}"
  end
end
puts "CAPTAIN_OPEN_AI_MODEL=#{InstallationConfig.find_by(name: 'CAPTAIN_OPEN_AI_MODEL')&.value.inspect}"
puts "CAPTAIN_OPEN_AI_ENDPOINT=#{InstallationConfig.find_by(name: 'CAPTAIN_OPEN_AI_ENDPOINT')&.value.inspect}"
puts "rubyllm_known_deepseek=#{RubyLLM.models.find('deepseek-ai/DeepSeek-V4.1-Flash') rescue 'not-found'}"
