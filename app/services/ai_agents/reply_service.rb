# Asks the company's OpenAI account what the agent should answer, given the
# conversation so far. Returns the reply text and whether to hand the
# conversation to the team.
#
# The key is the company's own (the OpenAI integration of the account), so the
# usage is billed to the company. Without a key the agent can't run.
class AiAgents::ReplyService
  class MissingApiKeyError < StandardError; end
  class ReplyError < StandardError; end

  HISTORY_LIMIT = 20

  SCHEMA = {
    type: 'object',
    properties: {
      reply: { type: 'string', description: 'Mensagem para o cliente' },
      handoff: { type: 'boolean', description: 'true para passar a conversa para a equipe' },
      handoff_reason: { type: 'string', description: 'Motivo da passagem para a equipe, ou vazio' }
    },
    required: %w[reply handoff handoff_reason],
    additionalProperties: false
  }.freeze

  # history: [{ role: 'user' | 'assistant', content: String }], oldest first,
  # ending with the customer's message.
  def initialize(agent:, history:)
    @agent = agent
    @history = history.last(HISTORY_LIMIT)
  end

  def perform
    raise MissingApiKeyError if api_key.blank?
    raise ReplyError, 'empty conversation' if @history.empty?

    parsed = ask_model
    {
      reply: parsed['reply'].to_s.strip,
      handoff: ActiveModel::Type::Boolean.new.cast(parsed['handoff']) || false,
      handoff_reason: parsed['handoff_reason'].to_s.strip
    }
  end

  def self.api_key_for(account)
    account.hooks.find_by(app_id: 'openai', status: 'enabled')&.settings&.dig('api_key').presence
  end

  private

  def ask_model
    Llm::Config.with_api_key(api_key, api_base: api_base) do |context|
      chat = context.chat(model: model, **Llm::Models.chat_options_for(model))
      chat.with_instructions(AiAgents::PromptBuilder.new(@agent).perform)
      chat.with_schema(SCHEMA)
      @history[0...-1].each { |message| chat.add_message(role: message[:role].to_sym, content: message[:content]) }
      parse(chat.ask(@history.last[:content]).content)
    end
  rescue MissingApiKeyError, ReplyError
    raise
  rescue StandardError => e
    raise ReplyError, e.message
  end

  def parse(content)
    return content.stringify_keys if content.is_a?(Hash)

    JSON.parse(content.to_s)
  rescue JSON::ParserError
    # A model that ignored the format still wrote an answer: send it as is.
    { 'reply' => content.to_s, 'handoff' => false, 'handoff_reason' => '' }
  end

  def api_key
    @api_key ||= self.class.api_key_for(@agent.account)
  end

  def model
    Llm::Config::DEFAULT_MODEL
  end

  # The key belongs to the company's OpenAI account, so it always goes to
  # OpenAI itself, never to an endpoint the installation set for its own key.
  def api_base
    'https://api.openai.com/v1'
  end
end
