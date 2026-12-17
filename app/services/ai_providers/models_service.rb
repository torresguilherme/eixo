# Lists the models a provider offers for a key (GET /models, the OpenAI way),
# for the model picker, and tells whether the key was refused.
#
# => { status: :ok | :unauthorized | :unavailable, models: ['model-id', ...] }
class AiProviders::ModelsService
  TIMEOUT_SECONDS = 8
  MAX_MODELS = 1000

  pattr_initialize [:provider!, :api_base!, :api_key!]

  def perform
    response = AiProviders::Http.get("#{api_base.to_s.chomp('/')}/models", headers: headers, timeout: TIMEOUT_SECONDS,
                                                                           guarded: provider == 'custom')
    return { status: :unauthorized, models: [] } if [401, 403].include?(response.status)
    return { status: :unavailable, models: [] } unless response.success?

    { status: :ok, models: model_ids(response.body) }
  rescue AiProviders::Http::UnsafeError, AiProviders::EndpointGuard::UnsafeEndpointError
    { status: :unsafe, models: [] }
  rescue AiProviders::Http::Error, JSON::ParserError => e
    Rails.logger.warn("[AiProviders::Models] #{provider}: #{e.class}")
    { status: :unavailable, models: [] }
  end

  private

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
