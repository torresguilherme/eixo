# The simulator: the same AiAgents::Pipeline as real conversations, with only
# the outside effects removed. Nothing is sent, nothing is saved in the
# memory tables and nothing is handed over. The memory lives in the request:
# the screen sends back what the previous answer returned, so a test
# conversation remembers like a real one. Each test is recorded as a sandbox
# run, because it uses the company's key like any other call.
class AiAgents::Sandbox
  class MissingApiKeyError < StandardError; end
  class LimitError < StandardError; end

  HISTORY_LIMIT = 30
  STATE_KEYS = %w[intent intents summary asked last_asks questions introduced_at no_progress last_action].freeze

  def initialize(agent:, messages:, memory: {}, version: nil)
    @agent = agent
    @messages = Array(messages).last(HISTORY_LIMIT)
    @memory = (memory || {}).to_h.stringify_keys
    @version = version
  end

  def perform
    config = AiProviders::Config.for(@agent.account)
    raise MissingApiKeyError if config.nil?
    raise LimitError if @agent.limits.exceeded(account_id: @agent.account_id)

    run = AiAgentRun.create!(account_id: @agent.account_id, inbox_id: @agent.inbox&.id, ai_agent_id: @agent.id, ai_agent_version: @version,
                             sandbox: true, status: 'running', started_at: Time.current)
    result = pipeline(config, run)
    finish(run, result)
    payload(result)
  rescue AiProviders::Completion::Error => e
    run&.finish!('failed', reason: "provider_#{e.kind}")
    raise
  rescue AiAgents::MonthlyBudget::Denied => e
    run&.finish!('failed', reason: e.message)
    raise LimitError, e.message
  end

  private

  def pipeline(config, run)
    @context = AiAgents::ContextBuilder.new(agent: @agent, history: @messages, facts: facts, state: state).build
    AiAgents::Pipeline.new(agent: @agent, config: config, context: @context, facts: facts, state: state, usage_run: run).perform
  end

  def facts
    @facts ||= AiAgents::Memory::FactSet.new(@memory['facts'].to_h)
  end

  def state
    @state ||= AiAgents::Memory::ConversationState.new(@memory['state'].to_h.slice(*STATE_KEYS))
  end

  def finish(run, result)
    usage = result.usage
    run.finish!(result.handoff? ? 'handed_off' : 'sent',
                reason: result.handoff? ? 'model_handoff' : nil, calls_count: usage[:calls], attempts: usage[:attempts],
                regenerations: usage[:regenerations], input_tokens: usage[:input_tokens],
                output_tokens: usage[:output_tokens], latency_ms: usage[:latency_ms], provider: usage[:provider],
                model: usage[:model], guard_codes: result.codes)
  end

  def payload(result)
    text = result.handoff? ? (result.reply.presence || @agent.handoff_text) : result.reply
    {
      reply: AiAgents::EmojiFilter.apply(text, @agent.emoji_mode), handoff: result.handoff?,
      handoff_reason: result.handoff_reason.to_s,
      memory: { facts: result.facts.facts, state: result.state.data.slice(*STATE_KEYS) },
      diagnostics: diagnostics(result)
    }
  end

  # What the screen can show about how the answer was made. Never the
  # instructions, the key or the model's raw output.
  def diagnostics(result)
    usage = result.usage
    { codes: result.codes, sources: Array(result.parsed&.dig(:claims)).pluck(:source).compact_blank.uniq,
      changed_facts: result.changed_keys, calls: usage[:calls], regenerations: usage[:regenerations],
      input_tokens: usage[:input_tokens], output_tokens: usage[:output_tokens], latency_ms: usage[:latency_ms],
      model: usage[:model], provider: usage[:provider] }.merge(AiAgents::Commerce::Evidence.of(result, @context))
  end
end
