class AiAgents::SuggestionRequest
  def initialize(conversation)
    @conversation = conversation
  end

  def current
    AiReplySuggestion.where(account_id: @conversation.account_id, conversation_id: @conversation.id).order(id: :desc).first
  end

  def enqueue(trigger: nil, previous_id: nil)
    created = false
    suggestion = AiAgents::ConversationLock.with(@conversation) do
      context = AiAgents::SuggestionContext.new(@conversation, lock: true)
      next unless allowed_to_queue?(context, trigger)

      previous = current
      next previous unless replace?(previous, trigger, previous_id)

      supersede(previous) if previous&.active?
      created = true
      create(context)
    end
    AiAgents::GenerateSuggestionJob.perform_later(suggestion.id) if created
    suggestion
  end

  private

  def allowed_to_queue?(context, trigger)
    return false unless context.eligible?
    return true unless trigger

    trigger.id == context.message.id && context.channel.on_schedule? && context.latest_message?(trigger)
  end

  def supersede(previous)
    previous.ai_agent_run.finish!('skipped', reason: 'context_changed') if previous.status == 'queued'
    previous.close!('stale')
  end

  def replace?(previous, trigger, previous_id)
    return true unless previous
    return true if trigger && trigger.id > previous.trigger_message_id

    previous.id == previous_id && (previous.expired? || !previous.status.in?(%w[queued generating]))
  end

  def create(context)
    run = AiAgentRun.create!(account_id: @conversation.account_id, conversation: @conversation, inbox_id: @conversation.inbox_id,
                             ai_agent_id: context.channel.ai_agent_id, ai_agent_version: context.version,
                             channel_type: @conversation.inbox.channel_type, suggestion: true, status: 'running')
    AiReplySuggestion.create!(account_id: @conversation.account_id, conversation: @conversation, trigger_message: context.message,
                              ai_agent_version: context.version, ai_agent_run: run, context_key: context.key, status: 'queued')
  end
end
