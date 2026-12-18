# What each provider accepts through its OpenAI-compatible chat API, so the
# agent sends the right request the first time instead of trying one that is
# known to fail:
#
#   structured     json_schema | json_object | prompt (format only described
#                  in the instructions; the reply is still validated)
#   output_param   max_tokens, or max_completion_tokens (OpenAI's newer models)
#   context_tokens how much input the model takes (the agent's own budget is
#                  usually smaller, see AiAgents::Limits)
#   extra          fields added to every request. DeepSeek's current models
#                  reason before answering by default; that reasoning is
#                  billed, slow, and in a real test used up the whole output
#                  budget in 20% of the calls (finish_reason "length", empty
#                  answer). A customer reply does not need it, so it is off.
#
# Instructions always go in a "system" message, which every provider here
# accepts. No temperature is sent: models that only take the default reject
# it, and a low temperature does not prevent made-up answers anyway.
#
# When a provider refuses the structured format anyway (a custom endpoint, a
# model that changed), the refusal is remembered for that provider, address
# and model, and the next requests go straight to the next format down.
module AiProviders::Capabilities
  Set = Struct.new(:structured, :output_param, :context_tokens, :max_output_tokens, :extra, keyword_init: true)

  LADDER = %w[json_schema json_object prompt].freeze
  DEFAULT = { structured: 'json_object', output_param: 'max_tokens', context_tokens: 32_000, max_output_tokens: 4096,
              extra: {} }.freeze
  PROVIDERS = {
    'openai' => { structured: 'json_schema', output_param: 'max_completion_tokens', context_tokens: 128_000 },
    'gemini' => { structured: 'json_schema', context_tokens: 128_000 },
    'deepseek' => { structured: 'json_object', context_tokens: 64_000, extra: { thinking: { type: 'disabled' } } },
    'openrouter' => { structured: 'json_object' },
    'groq' => { structured: 'json_object' },
    'mistral' => { structured: 'json_object' },
    'xai' => { structured: 'json_object', context_tokens: 128_000 },
    # Anthropic's OpenAI-compatible endpoint ignores response_format.
    'anthropic' => { structured: 'prompt', context_tokens: 200_000 },
    'custom' => { structured: 'prompt', context_tokens: 8_000 }
  }.freeze
  LEARNED_TTL = 7.days

  module_function

  def for(config)
    base = DEFAULT.merge(PROVIDERS.fetch(config.provider.to_s, {}))
    learned = Rails.cache.read(cache_key(config))
    base = base.merge(structured: learned) if learned && LADDER.index(learned).to_i > LADDER.index(base[:structured]).to_i
    Set.new(**base)
  end

  # The provider refused `mode`: use the next one down from now on.
  def downgrade!(config, mode)
    lower = LADDER[LADDER.index(mode.to_s).to_i + 1]
    return if lower.nil?

    Rails.cache.write(cache_key(config), lower, expires_in: LEARNED_TTL)
    lower
  end

  def cache_key(config)
    "ai_providers:structured:#{Digest::SHA256.hexdigest([config.provider, config.api_base, config.model].join('|'))[0, 24]}"
  end
end
