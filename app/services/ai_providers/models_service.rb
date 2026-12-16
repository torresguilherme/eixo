# Lists the models a provider offers for a key (GET /models, the OpenAI way),
# for the model picker, and tells whether the key was refused.
#
# => { status: :ok | :unauthorized | :unavailable, models: ['model-id', ...] }
class AiProviders::ModelsService
  TIMEOUT_SECONDS = 8
  MAX_MODELS = 1000

  pattr_initialize [:provider!, :api_base!, :api_key!]

  def perform
    AiProviders::EndpointGuard.check!(api_base) if provider == 'custom'
    response = connection.get("#{api_base.to_s.chomp('/')}/models") { |request| request.headers.merge!(headers) }
    return { status: :unauthorized, models: [] } if [401, 403].include?(response.status)
    return { status: :unavailable, models: [] } unless response.success?

    { status: :ok, models: model_ids(response.body) }
  rescue AiProviders::EndpointGuard::UnsafeEndpointError
    { status: :unsafe, models: [] }
  rescue Faraday::Error, JSON::ParserError => e
    Rails.logger.warn("[AiProviders::Models] #{provider}: #{e.class} #{e.message}")
    { status: :unavailable, models: [] }
  end

  private

  def connection
    Faraday.new do |faraday|
      faraday.options.timeout = TIMEOUT_SECONDS
      faraday.options.open_timeout = TIMEOUT_SECONDS
    end
  end

  # Anthropic reads its key from x-api-key; everyone else from the bearer token.
  def headers
    base = { 'Authorization' => "Bearer #{api_key}", 'Accept' => 'application/json' }
    provider == 'anthropic' ? base.merge('x-api-key' => api_key, 'anthropic-version' => '2023-06-01') : base
  end

  def model_ids(body)
    data = JSON.parse(body.to_s)
    list = data.is_a?(Hash) ? Array(data['data'] || data['models']) : Array(data)
    list.filter_map { |item| (item.is_a?(Hash) ? item['id'] || item['name'] : item).to_s.delete_prefix('models/').presence }
        .uniq.sort.first(MAX_MODELS)
  end
end
