# One question to the company's AI, answered as JSON (a Hash). A model that
# ignored the format still wrote an answer: it comes back under 'text'.
#
# Goes through AiProviders::Completion like the AI agent: one HTTP call per
# attempt, the structured format each provider accepts, and the address
# protection for custom providers (AiProviders::Http). A provider that refuses
# the structured format is asked once more with the next format down.
class AiProviders::Chat
  class Error < StandardError; end

  TIMEOUT = 30
  MAX_OUTPUT_TOKENS = 800

  def initialize(config:, instructions:, schema:)
    @config = config
    @instructions = instructions
    @schema = schema
  end

  # history: [{ role: 'user' | 'assistant', content: }] before the question.
  def ask(question, history: [])
    parse(complete(messages(question, history)).content)
  rescue AiProviders::Completion::Error => e
    raise Error, e.message
  end

  private

  def complete(messages)
    attempts = 0
    begin
      attempts += 1
      AiProviders::Completion.new(config: @config, timeout: TIMEOUT)
                             .call(messages: messages, schema: @schema, max_output_tokens: MAX_OUTPUT_TOKENS)
    rescue AiProviders::Completion::Error => e
      raise unless e.kind == :unsupported_format && attempts == 1 && downgrade

      retry
    end
  end

  def downgrade
    AiProviders::Capabilities.downgrade!(@config, AiProviders::Capabilities.for(@config).structured).present?
  end

  def messages(question, history)
    [{ role: 'system', content: "#{@instructions}\n\n#{json_hint}" },
     *history.map { |message| { role: message[:role].to_s, content: message[:content].to_s } },
     { role: 'user', content: question }]
  end

  def json_hint
    "Responda somente com um objeto JSON, sem texto antes ou depois, com as chaves: #{@schema[:properties].keys.join(', ')}."
  end

  def parse(content)
    text = content.to_s.strip.sub(/\A```(?:json)?\s*/i, '').sub(/\s*```\z/, '')
    parsed = JSON.parse(text[/\{.*\}/m] || text)
    parsed.is_a?(Hash) ? parsed : { 'text' => content.to_s.strip }
  rescue JSON::ParserError
    { 'text' => content.to_s.strip }
  end
end
