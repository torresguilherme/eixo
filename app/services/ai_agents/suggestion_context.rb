class AiAgents::SuggestionContext
  attr_reader :channel, :version, :message

  def initialize(conversation, lock: false)
    @conversation = conversation
    @channel = AiAgentChannel.find_by(account_id: conversation.account_id, inbox_id: conversation.inbox_id)
    return unless channel&.suggests?

    @agent = channel.ai_agent
    lock_configuration if lock
    return unless channel && @agent

    @settings = AiAccountSetting.find_by(account_id: conversation.account_id)
    @version = @agent.versions.find_by(status: 'published')
    @message = dialogue.incoming.reorder(id: :desc).first
  end

  def eligible?
    enabled_channel? && @conversation.status.in?(%w[open pending]) && @conversation.can_reply?
  end

  def agent
    AiAgents::Runtime.build(@agent, channel: channel, config: version.config)
  end

  def key(memory: AiContactMemory.for(@conversation.contact))
    Digest::SHA256.hexdigest([conversation_identity, message.id, dialogue.maximum(:id), channel.id, stamp(channel),
                              version.id, stamp(@agent), stamp(@settings), memory_identity(memory)].to_json)
  end

  def current?(suggestion, **)
    eligible? && !suggestion.expired? && suggestion.context_key == key(**)
  end

  def latest_message?(trigger)
    dialogue.maximum(:id) == trigger.id
  end

  private

  def lock_configuration
    @conversation.account.lock!('FOR KEY SHARE')
    @agent = AiAgent.lock('FOR SHARE').find_by(id: channel.ai_agent_id)
    @channel = AiAgentChannel.lock('FOR SHARE').find_by(id: channel.id) if @agent
  end

  def enabled_channel?
    message && version && channel.suggests? && @agent.enabled? && !@settings&.paused?
  end

  def dialogue
    @conversation.messages.where(private: false, message_type: %i[incoming outgoing])
  end

  def conversation_identity
    @conversation.attributes.values_at('id', 'contact_id', 'inbox_id', 'status', 'assignee_id', 'assignee_agent_bot_id', 'team_id') +
      [stamp(@conversation), @conversation.additional_attributes[AiAgent::HANDOFF_ATTRIBUTE]]
  end

  def memory_identity(memory)
    [stamp(@conversation.contact), memory.history_after&.iso8601(6), memory.disabled?, (stamp(memory) if memory.facts.present?)]
  end

  def stamp(record)
    record&.updated_at&.iso8601(6)
  end
end
