class AiAgents::SuggestionGenerator
  def initialize(suggestion)
    @suggestion = suggestion
    @conversation = suggestion.conversation
    @run = suggestion.ai_agent_run
  end

  def perform
    return unless claim

    config = AiProviders::Config.for(@conversation.account)
    return finish('blocked', 'missing_api_key') unless config

    agent = @context.agent
    limit = agent.limits.exceeded(account_id: @conversation.account_id, conversation_id: @conversation.id)
    return finish('blocked', limit) if limit

    @turn = AiAgents::LiveTurn.new(agent, @conversation)
    result = @turn.perform(config, message_id: @suggestion.trigger_message_id, usage_run: @run)
    evidence = AiAgents::ExecutionEvidence.new(agent, @turn.context)
    deliver(result, evidence, agent.limits)
  rescue AiProviders::Completion::Error => e
    finish('blocked', "provider_#{e.kind}")
  rescue AiAgents::MonthlyBudget::Denied => e
    finish('blocked', e.message)
  rescue AiAgents::Pipeline::Stopped
    finish('blocked', 'agent_stopped')
  end

  private

  def deliver(result, evidence, limits)
    if result.handoff? || result.loop_limit_reached?(limits)
      finish('blocked', 'model_handoff', result: result, evidence: evidence)
    else
      finish('ready', nil, result: result, evidence: evidence)
    end
  end

  def claim
    AiAgents::ConversationLock.with(@conversation) do
      @suggestion.reload
      next false unless @suggestion.status == 'queued'

      @context = AiAgents::SuggestionContext.new(@conversation)
      next invalidate_before_start unless @context.current?(@suggestion)

      @suggestion.update!(status: 'generating')
      @run.update!(started_at: Time.current)
      true
    end
  end

  def invalidate_before_start
    @suggestion.close!('stale')
    @run.finish!('skipped', reason: 'context_changed')
    AiAgents::SuggestionNotification.deliver(@conversation)
    false
  end

  def finish(status, reason, result: nil, evidence: nil)
    AiAgents::ConversationLock.with(@conversation) do
      recorded = current_result? &&
                 AiAgents::Commerce::Freshness.new(@conversation.account, (evidence.commercial(result) if result)).hold do
                   AiAgents::ExecutionEvidence.with_live_knowledge(@conversation.account_id, evidence&.origins) do
                     store_result(status, reason, result, evidence)
                   end
                 end
      unless recorded
        @suggestion.reload.close!('stale')
        @run.reload.finish!('skipped', reason: 'context_changed', **metrics(result, evidence))
      end
    end
    AiAgents::SuggestionNotification.deliver(@conversation)
  end

  def store_result(status, reason, result, evidence)
    if status == 'ready'
      filtered = AiAgents::EmojiFilter.apply(result.reply, @context.agent.emoji_mode)
      content = AiAgents::Redactor.call(filtered, limit: nil)
    end
    @suggestion.update!(status: status, content: content)
    @run.finish!(run_status(status), reason: reason, **metrics(result, evidence))
  end

  def current_result?
    current = AiAgents::SuggestionContext.new(@conversation, lock: true)
    @suggestion.reload.status == 'generating' && current.current?(@suggestion)
  end

  def run_status(status)
    status == 'ready' ? 'suggested' : 'failed'
  end

  def metrics(result, evidence)
    return {} unless result

    usage = result.usage
    { calls_count: usage[:calls], attempts: usage[:attempts], regenerations: usage[:regenerations],
      input_tokens: usage[:input_tokens], output_tokens: usage[:output_tokens], latency_ms: usage[:latency_ms],
      provider: usage[:provider], model: usage[:model], guard_codes: result.codes, evidence: evidence.for_result(result) }
  end
end
