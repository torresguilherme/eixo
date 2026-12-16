# The AI providers a company can plug in. All of them speak the OpenAI chat
# API (most providers offer it; aggregators such as OpenRouter give access to
# many models with one key), so one client covers every option. "custom"
# takes any other OpenAI-compatible address.
module AiProviders::Catalog
  PROVIDERS = {
    'openrouter' => { name: 'OpenRouter', api_base: 'https://openrouter.ai/api/v1', default_model: 'openai/gpt-4.1-mini',
                      keys_url: 'https://openrouter.ai/keys' },
    'openai' => { name: 'OpenAI', api_base: 'https://api.openai.com/v1', default_model: Llm::Config::DEFAULT_MODEL,
                  keys_url: 'https://platform.openai.com/api-keys' },
    'anthropic' => { name: 'Anthropic (Claude)', api_base: 'https://api.anthropic.com/v1', default_model: 'claude-sonnet-5-5',
                     keys_url: 'https://console.anthropic.com/settings/keys' },
    'gemini' => { name: 'Google Gemini', api_base: 'https://generativelanguage.googleapis.com/v1beta/openai',
                  default_model: 'gemini-2.5-flash', keys_url: 'https://aistudio.google.com/apikey' },
    'groq' => { name: 'Groq', api_base: 'https://api.groq.com/openai/v1', default_model: 'llama-3.3-70b-versatile',
                keys_url: 'https://console.groq.com/keys' },
    'deepseek' => { name: 'DeepSeek', api_base: 'https://api.deepseek.com/v1', default_model: 'deepseek-chat',
                    keys_url: 'https://platform.deepseek.com/api_keys' },
    'mistral' => { name: 'Mistral', api_base: 'https://api.mistral.ai/v1', default_model: 'mistral-small-latest',
                   keys_url: 'https://console.mistral.ai/api-keys' },
    'xai' => { name: 'xAI (Grok)', api_base: 'https://api.x.ai/v1', default_model: 'grok-3-mini',
               keys_url: 'https://console.x.ai' },
    'custom' => { name: 'Outro (compatível com OpenAI)', api_base: nil, default_model: nil, keys_url: nil }
  }.freeze

  def self.ids
    PROVIDERS.keys
  end

  def self.fetch(id)
    PROVIDERS[id.to_s]
  end

  def self.as_json
    PROVIDERS.map { |id, provider| provider.merge(id: id) }
  end
end
