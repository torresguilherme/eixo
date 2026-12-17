# A scripted OpenAI-compatible provider for AI agent specs. Every request goes
# through the real AiProviders::Completion HTTP code and is recorded; answers
# come from a queue. No real or paid call is ever made.
#
#   provider = FakeAiProvider.new(self)                 # inside an example
#   provider.reply(reply: 'Oi!')                         # a valid answer
#   provider.respond_with('texto solto')                 # an invalid answer
#   provider.error(503)                                  # an HTTP failure
#   provider.timeout
#   provider.during_next { ... }                        # runs while the model "thinks"
#   provider.requests.last['messages']                   # what the model got
class FakeAiProvider
  BASE = 'https://api.deepseek.com/v1'.freeze

  attr_reader :requests

  DEFAULTS = { reply: '', handoff: false, handoff_reason: '', intent: 'dúvida', summary: '', introduces_self: false,
               asks: [], facts: [], claims: [] }.freeze

  def self.answer(**attributes)
    DEFAULTS.merge(attributes).to_json
  end

  def initialize(example, base: BASE)
    @example = example
    @queue = []
    @requests = []
    @hooks = []
    stub(base)
  end

  def reply(**attributes)
    respond_with(self.class.answer(**attributes))
  end

  def respond_with(content, usage: { prompt_tokens: 120, completion_tokens: 30 })
    body = { id: 'cmpl', object: 'chat.completion', model: 'deepseek-chat',
             choices: [{ index: 0, finish_reason: 'stop', message: { role: 'assistant', content: content } }], usage: usage }
    @queue << { status: 200, body: body.to_json, headers: { 'Content-Type' => 'application/json' } }
    self
  end

  def error(status, message = 'erro do provedor', headers: {})
    @queue << { status: status, body: { error: { message: message } }.to_json, headers: { 'Content-Type' => 'application/json' }.merge(headers) }
    self
  end

  def timeout
    @queue << :timeout
    self
  end

  # Runs while the provider is "thinking" about the next request (a team
  # member replying, the customer writing again...).
  def during_next(&block)
    @hooks << block
    self
  end

  def calls
    @requests.size
  end

  def last_messages
    @requests.last&.dig('messages') || []
  end

  private

  def stub(base)
    queue = @queue
    requests = @requests
    hooks = @hooks
    @example.stub_request(:post, "#{base}/chat/completions").to_return do |request|
      requests << JSON.parse(request.body).merge('authorization' => request.headers['Authorization'])
      hooks.shift&.call
      response = queue.shift
      raise Faraday::TimeoutError, 'timeout' if response == :timeout
      raise 'FakeAiProvider: no scripted answer left' if response.nil?

      response
    end
  end
end
