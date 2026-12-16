# One question to the company's AI, answered as JSON (a Hash). A model that
# ignored the format still wrote an answer: it comes back under 'text'.
#
# Every provider is called through the OpenAI chat API. Structured output is
# asked first; providers that refuse it get the same question with the JSON
# format spelled out in the instructions instead.
class AiProviders::Chat
  class Error < StandardError; end

  def initialize(config:, instructions:, schema:)
    @config = config
    @instructions = instructions
    @schema = schema
  end

  # history: [{ role: 'user' | 'assistant', content: }] before the question.
  def ask(question, history: [])
    AiProviders::EndpointGuard.check!(@config.api_base) if @config.custom?
    begin
      run(question, history, structured: true)
    rescue RubyLLM::BadRequestError
      run(question, history, structured: false)
    end
  rescue StandardError => e
    raise Error, e.message
  end

  private

  def run(question, history, structured:)
    Llm::Config.with_api_key(@config.api_key, api_base: @config.api_base) do |context|
      chat = context.chat(model: @config.model, provider: :openai, assume_model_exists: true)
      chat.with_instructions(structured ? @instructions : "#{@instructions}\n\n#{json_hint}")
      chat.with_schema(@schema) if structured
      history.each { |message| chat.add_message(role: message[:role].to_sym, content: message[:content]) }
      parse(chat.ask(question).content)
    end
  end

  def json_hint
    "Responda somente com um objeto JSON, sem texto antes ou depois, com as chaves: #{@schema[:properties].keys.join(', ')}."
  end

  def parse(content)
    return content.stringify_keys if content.is_a?(Hash)

    text = content.to_s.strip.sub(/\A```(?:json)?\s*/i, '').sub(/\s*```\z/, '')
    JSON.parse(text[/\{.*\}/m] || text)
  rescue JSON::ParserError
    { 'text' => content.to_s.strip }
  end
end
