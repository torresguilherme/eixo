# Asks the company's AI what the agent should answer, given the conversation
# so far. Returns the reply text and whether to hand the conversation to the
# team.
#
# The provider, key and model are the company's own (AiProviders::Config), so
# the usage is billed to the company. Without a key the agent can't run.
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
    raise MissingApiKeyError if config.nil?
    raise ReplyError, 'empty conversation' if @history.empty?

    parsed = ask_model
    {
      reply: (parsed['reply'] || parsed['text']).to_s.strip,
      handoff: ActiveModel::Type::Boolean.new.cast(parsed['handoff']) || false,
      handoff_reason: parsed['handoff_reason'].to_s.strip
    }
  end

  # Whether the company has an AI configured (any provider).
  def self.api_key_for(account)
    AiProviders::Config.for(account)&.api_key
  end

  private

  def ask_model
    chat = AiProviders::Chat.new(config: config, instructions: AiAgents::PromptBuilder.new(@agent).perform, schema: SCHEMA)
    chat.ask(@history.last[:content], history: @history[0...-1])
  rescue AiProviders::Chat::Error => e
    raise ReplyError, e.message
  end

  # The company's own AI (provider, key and model chosen in the AI settings).
  def config
    @config ||= AiProviders::Config.for(@agent.account)
  end
end
