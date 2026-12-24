# One replay of a fictional conversation. The version supplies behavior and
# pins; only the selected agent's real settings are read for operating limits.
class AiAgents::LabTurn
  class InvalidInput < StandardError; end

  HISTORY_LIMIT = 30
  MEMORY_LIMIT = 12.kilobytes
  STATE_KEYS = %w[intent intents summary asked last_asks questions introduced_at no_progress last_action].freeze

  def initialize(version:, messages:, memory:, recordings:, channel: nil)
    @version = version
    saved_agent = version.ai_agent
    channel ||= saved_agent.channels.order(:id).first
    @agent = AiAgents::Runtime.build(saved_agent, channel: channel, config: version.config)
    @messages = self.class.history(messages)
    @recordings = self.class.recordings(recordings)
    raise InvalidInput unless memory.is_a?(Hash) && memory.values.all?(Hash)

    @memory = memory.deep_stringify_keys
    raise InvalidInput if @memory.to_json.bytesize > MEMORY_LIMIT
  end

  def self.history(messages)
    raise InvalidInput unless messages.is_a?(Array) && messages.length.in?(1..HISTORY_LIMIT)

    history = messages.map do |message|
      raise InvalidInput unless valid_message?(message)

      message.slice(:role, :content)
    end
    raise InvalidInput if history.last[:role] != 'user' || history.last[:content].blank?

    history
  end

  def self.valid_message?(message)
    message.is_a?(Hash) && message[:role].in?(%w[user assistant]) && message[:content].is_a?(String) &&
      message[:content].length.in?(1..AiAgents::ContextBuilder::MESSAGE_CHAR_LIMIT)
  end
  private_class_method :valid_message?

  def self.recordings(recordings)
    raise InvalidInput unless recordings.is_a?(Array) && recordings.size <= AiAgents::ReplayCompletion::RECORDING_LIMIT &&
                              recordings.all? { |text| text.is_a?(String) && text.bytesize <= AiAgents::ReplayCompletion::RESPONSE_LIMIT }

    recordings
  end

  def perform
    facts = AiAgents::Memory::FactSet.new(fictional_facts)
    state = AiAgents::Memory::ConversationState.new(fictional_state)
    context = AiAgents::ContextBuilder.new(agent: @agent, history: @messages, facts: facts, state: state).build
    replay = AiAgents::ReplayCompletion.new(@recordings)
    pipeline = AiAgents::Pipeline.new(agent: @agent, config: AiAgents::ReplayCompletion::CONFIG, context: context,
                                      facts: facts, state: state, completion_factory: ->(**) { replay })
    outcome(pipeline.perform, context)
  end

  private

  def fictional_facts
    @memory.fetch('facts', {}).to_h.slice(*AiAgents::Memory::FactSet::KEYS).filter_map do |key, entry|
      next unless entry.is_a?(Hash) && entry['value'].is_a?(String)
      next if entry['value'].match?(AiAgents::Memory::FactSet::INSTRUCTION)

      value = entry['value'].truncate(AiAgents::Memory::FactSet::VALUE_LIMIT)
      [key, { 'value' => value, 'status' => entry['status'].presence_in(%w[confirmed unconfirmed inferred]) || 'unconfirmed',
              'source' => 'fictional', 'updated_at' => Time.current.utc.iso8601 }]
    end.to_h
  end

  def fictional_state
    state = @memory.fetch('state', {}).to_h.slice(*STATE_KEYS)
    state['asked'] = Array(state['asked']).grep(Hash).last(AiAgents::Memory::ConversationState::ASKED_LIMIT)
    state['no_progress'] = state['no_progress'].to_s.to_i.clamp(0, @agent.limits.loop_limit)
    state
  end

  def outcome(result, context)
    loop_limit = result.loop_limit_reached?(@agent.limits)
    handoff = loop_limit || result.handoff?
    result.state.record_handoff if handoff
    reply = loop_limit ? @agent.handoff_text : (result.reply.presence || @agent.handoff_text)
    {
      reply: AiAgents::Redactor.call(AiAgents::EmojiFilter.apply(reply, @agent.emoji_mode), limit: nil), handoff: handoff,
      handoff_reason: handoff_reason(result, loop_limit),
      memory: redact_memory(facts: result.facts.facts, state: result.state.data.slice(*STATE_KEYS)),
      diagnostics: AiAgents::LabDiagnostics.new(@version, @agent, context, result).as_json
    }
  end

  def redact_memory(data)
    case data
    when Hash then data.transform_values { |value| redact_memory(value) }
    when Array then data.map { |value| redact_memory(value) }
    when String then AiAgents::Redactor.call(data, limit: nil)
    else data
    end
  end

  def handoff_reason(result, loop_limit)
    return 'no_progress' if loop_limit
    return unless result.handoff?

    result.parsed ? 'model_handoff' : 'guard_blocked'
  end
end
