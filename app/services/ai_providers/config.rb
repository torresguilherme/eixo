# Which AI the company uses: the provider chosen in the AI settings, or, for
# companies set up before that existed, the OpenAI integration key.
#
#   config = AiProviders::Config.for(account)
#   config&.api_key / api_base / model / provider
class AiProviders::Config
  APP_ID = 'ai_provider'.freeze

  attr_reader :provider, :api_base, :api_key, :model

  def initialize(provider:, api_base:, api_key:, model:)
    @provider = provider
    @api_base = api_base.to_s.chomp('/')
    @api_key = api_key
    @model = model.presence || AiProviders::Catalog.fetch(provider)&.dig(:default_model) || Llm::Config::DEFAULT_MODEL
  end

  def self.for(account)
    from_hook(account.hooks.find_by(app_id: APP_ID, status: 'enabled')) || legacy_openai(account)
  end

  def self.from_hook(hook)
    settings = hook&.settings || {}
    return if settings['api_key'].blank?

    provider = settings['provider'].presence || 'custom'
    api_base = endpoint(provider, settings['api_base'])
    return if api_base.blank?

    new(provider: provider, api_base: api_base, api_key: settings['api_key'], model: settings['model'])
  end

  def self.endpoint(provider, custom_base)
    provider == 'custom' ? custom_base : AiProviders::Catalog.fetch(provider)&.dig(:api_base)
  end

  def self.legacy_openai(account)
    key = account.hooks.find_by(app_id: 'openai', status: 'enabled')&.settings&.dig('api_key').presence
    return unless key

    new(provider: 'openai', api_base: AiProviders::Catalog.fetch('openai')[:api_base], api_key: key, model: nil)
  end

  def custom?
    provider == 'custom'
  end
end
