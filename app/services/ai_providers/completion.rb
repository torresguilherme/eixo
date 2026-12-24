# One request to a provider's OpenAI-compatible chat API, with everything the
# agent needs under its own control:
#
# - exactly one HTTP call per #call (no hidden retries: AiAgents::Pipeline
#   decides whether a failure is worth another attempt);
# - a short timeout;
# - the structured format each provider supports (AiProviders::Capabilities);
# - token usage and latency for limits and monitoring;
# - nothing logged: no bodies, no headers, and error messages pass through
#   AiAgents::Redactor.
#
#   AiProviders::Completion.new(config: config, timeout: 25)
#     .call(messages: [{ role: 'system', content: '...' }, ...], schema: SCHEMA, max_output_tokens: 800)
#   # => Response(content:, input_tokens:, output_tokens:, model:, latency_ms:, structured:)
class AiProviders::Completion
  Response = Struct.new(:content, :input_tokens, :output_tokens, :cached_input_tokens, :model, :latency_ms, :structured, keyword_init: true)

  # kind: :auth, :rate_limit, :timeout, :unavailable, :bad_request,
  #       :unsupported_format, :invalid_response, :unsafe_endpoint
  class Error < StandardError
    attr_reader :kind, :retry_after, :usage

    # usage: tokens the provider billed for a call that still failed (an empty answer).
    def initialize(kind, message = nil, retry_after: nil, usage: nil)
      @kind = kind
      @retry_after = retry_after
      @usage = usage
      super(AiAgents::Redactor.call(message || kind.to_s))
    end

    def transient?
      %i[rate_limit timeout unavailable].include?(kind)
    end
  end

  FORMAT_HINT = /response_format|json_schema|json_object|structured|schema/i

  def initialize(config:, timeout: 25, capabilities: nil)
    @config = config
    @timeout = timeout
    @capabilities = capabilities || AiProviders::Capabilities.for(config)
  end

  attr_reader :capabilities

  def call(messages:, schema:, max_output_tokens:)
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    response = post(payload(messages, schema, max_output_tokens))
    parse(response, started)
  rescue AiProviders::Http::TimeoutError
    raise Error.new(:timeout, 'provider timeout')
  rescue AiProviders::Http::UnsafeError => e
    raise Error.new(:unsafe_endpoint, "unsafe endpoint: #{e.message}")
  rescue AiProviders::Http::Error
    raise Error.new(:unavailable, 'provider unreachable')
  end

  private

  def payload(messages, schema, max_output_tokens)
    body = @capabilities.extra.to_h.merge(model: @config.model, messages: messages, stream: false)
    body[@capabilities.output_param.to_sym] = [max_output_tokens, @capabilities.max_output_tokens].min
    format = response_format(schema)
    body[:response_format] = format if format
    body
  end

  def response_format(schema)
    case @capabilities.structured
    when 'json_schema' then { type: 'json_schema', json_schema: { name: 'agent_reply', strict: true, schema: schema } }
    when 'json_object' then { type: 'json_object' }
    end
  end

  def post(body)
    AiProviders::Http.post("#{@config.api_base.chomp('/')}/chat/completions",
                           headers: { 'Authorization' => "Bearer #{@config.api_key}", 'Content-Type' => 'application/json',
                                      'Accept' => 'application/json' },
                           body: body.to_json, timeout: @timeout, guarded: @config.custom?)
  end

  def parse(response, started)
    raise_for_status(response) unless response.success?

    data = JSON.parse(response.body.to_s)
    content = data.dig('choices', 0, 'message', 'content')
    usage = usage_of(data)
    raise Error.new(:invalid_response, 'empty completion', usage: usage) unless content.is_a?(String) && content.strip.present?

    Response.new(content: content, **usage, model: data['model'].presence || @config.model, latency_ms: elapsed_ms(started),
                 structured: @capabilities.structured)
  rescue JSON::ParserError
    raise Error.new(:invalid_response, 'provider answered something that is not JSON')
  end

  def usage_of(data)
    usage = data.is_a?(Hash) && data['usage'].is_a?(Hash) ? data['usage'] : {}
    { input_tokens: token_count(usage['prompt_tokens']), output_tokens: token_count(usage['completion_tokens']),
      cached_input_tokens: token_count(usage.dig('prompt_tokens_details', 'cached_tokens')) }
  end

  def token_count(value)
    value if value.is_a?(Integer) && !value.negative?
  end

  def elapsed_ms(started)
    ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - started) * 1000).round
  end

  def raise_for_status(response)
    message = error_message(response)
    case response.status
    when 401, 403 then raise Error.new(:auth, message)
    when 429 then raise Error.new(:rate_limit, message, retry_after: Array(response.headers['retry-after']).first.to_i)
    when 400, 404, 422 then raise Error.new(message.match?(FORMAT_HINT) ? :unsupported_format : :bad_request, message)
    else raise Error.new(:unavailable, "#{response.status} #{message}")
    end
  end

  def error_message(response)
    data = JSON.parse(response.body.to_s)
    return response.body.to_s unless data.is_a?(Hash)

    error = data['error']
    ((error['message'] if error.is_a?(Hash)) || data['message'] || error).to_s
  rescue JSON::ParserError
    response.body.to_s
  end
end
