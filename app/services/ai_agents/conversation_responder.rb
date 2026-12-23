# Answers a customer's message with the AI agent of the inbox's channel. Steps:
#
# 1. Quick checks: the company has not paused its agents, the agent is on and
#    the channel answers automatically right now, the conversation is still the
#    agent's (open, not handed over, no person from the team replied) and the
#    message is the customer's latest (several quick messages get one answer).
# 2. Claim: an AiAgentRun keyed by (conversation, message). A repeated job, a
#    Sidekiq retry or a duplicated webhook finds it and stops; a run abandoned
#    by a dead worker is taken over after AiAgentRun::STALE_AFTER.
# 3. Limits (AiAgents::Limits): over budget, the team takes over.
# 4. Pipeline (AiAgents::Pipeline): context, provider, validation. No
#    transaction is open and the database connection goes back to the pool
#    while the provider thinks.
# 5. Commit, under the conversation lock (AiAgents::ConversationLock): check
#    again that nothing changed (a pause, the channel or agent turned off, a
#    newer customer message, a team reply, a handover, the run taken over),
#    then send, save the memory and close the
#    run, all in one transaction. An answer built on an outdated conversation
#    is dropped, never sent.
#
# Every automated text (reply, handover, fallback) goes through the emoji
# setting (AiAgents::EmojiFilter).
class AiAgents::ConversationResponder
  # A message waiting longer than this (queue backlog) is not answered by the
  # agent any more: the team is told instead.
  MAX_DELAY = 10.minutes

  def initialize(message, job_id: nil)
    @message = message
    @conversation = message.conversation
    @channel = AiAgentChannel.includes(:ai_agent, :inbox).find_by(inbox_id: @conversation.inbox_id)
    @agent = AiAgents::Runtime.build(@channel.ai_agent, channel: @channel) if @channel
    @job_id = job_id || SecureRandom.uuid
  end

  def perform
    return unless should_answer?
    return note_delay if @message.created_at < MAX_DELAY.ago

    @run = claim_run
    return if @run.nil?

    return skip('memory_updated', nil) if memory.context_expired?(@message)

    limit = @agent.limits.exceeded(account_id: @conversation.account_id, conversation_id: @conversation.id)
    return commit_handoff(nil, reason_text(limit), limit) if limit

    answer
  end

  def should_answer?
    customer_message? && on_duty? && agent_owns_conversation? && latest_customer_message?
  end

  private

  def claim_run
    @version = @channel.ai_agent.versions.find_by(status: 'published')
    @agent = AiAgents::Runtime.build(@channel.ai_agent, channel: @channel, config: @version.config) if @version
    AiAgentRun.claim(message: @message, agent: @agent, job_id: @job_id, ai_agent_version_id: @version&.id)
  end

  def answer
    config = AiProviders::Config.for(@conversation.account)
    return commit_handoff(nil, I18n.t('ai_agents.errors.missing_api_key', locale: locale), 'missing_api_key') if config.nil?

    deliver(run_pipeline(config))
  rescue AiAgents::MonthlyBudget::Denied => e
    return if e.message == 'usage_already_reserved'

    commit_handoff(nil, I18n.t('ai_agents.usage.limit_reached', locale: locale), e.message)
  rescue AiAgents::Pipeline::Stopped
    skip('agent_stopped', nil)
  rescue AiProviders::Completion::Error => e
    log_failure(e)
    commit_handoff(nil, reason_text("provider_#{e.kind == :auth ? 'auth' : 'failed'}"), "provider_#{e.kind}")
  end

  def deliver(result)
    return commit_handoff(nil, reason_text('no_progress'), 'no_progress', result) if result.loop_limit_reached?(@agent.limits)
    return commit_handoff(result.reply, result.handoff_reason, 'model_handoff', result) if result.handoff?

    commit_reply(result)
  end

  def run_pipeline(config)
    turn = AiAgents::LiveTurn.new(@agent, @conversation, memory: memory)
    @evidence = AiAgents::ExecutionEvidence.new(@agent, turn.context)
    turn.perform(config, message_id: @message.id, usage_run: @run)
  end

  # --- checks --------------------------------------------------------------

  def on_duty?
    @channel.present? && @channel.answering_now?
  end

  def customer_message?
    @message.incoming? && !@message.private?
  end

  def agent_owns_conversation?
    (@conversation.open? || @conversation.pending?) && !handed_off? && !team_replied? && !AutomationFlowRun.asking?(@conversation)
  end

  def handed_off?
    ActiveModel::Type::Boolean.new.cast((@conversation.additional_attributes || {})[AiAgent::HANDOFF_ATTRIBUTE])
  end

  def team_replied?
    @conversation.messages.outgoing.exists?(private: false, sender_type: 'User')
  end

  def latest_customer_message?
    @conversation.messages.incoming.maximum(:id) == @message.id
  end

  def configuration_change
    return 'agent_stopped' if AiAccountSetting.paused?(@conversation.account_id)

    agent = @channel.lock_answering_agent
    return 'agent_stopped' unless agent

    'version_changed' unless agent.versions.find_by(status: 'published')&.id == @version&.id
  end

  def conversation_moved_on
    return 'newer_message' unless latest_customer_message?
    return 'team_replied' if team_replied?
    return 'handed_off' if handed_off?
    return 'salesbot_asking' if AutomationFlowRun.asking?(@conversation)

    'conversation_closed' unless @conversation.open? || @conversation.pending?
  end

  def run_still_mine?
    @run.reload(lock: true).running? && @run.claimed_by == @job_id
  end

  # --- commit ----------------------------------------------------------------

  def commit_reply(result)
    commit_with_current_memory(result) do |current|
      reply = create_message(content: filtered(result.reply))
      memory.save(result, current: current, agent_id: @agent.id)
      @run.finish!('sent', **run_numbers(result), reply_message_id: reply.id)
    end
    log_run
  end

  def commit_handoff(text, reason, code, result = nil)
    commit_with_current_memory(result) do |current|
      reply = create_message(content: filtered(text.presence || @agent.handoff_text(conversation_language: @conversation.language)))
      create_message(content: handoff_note(reason, result), private: true)
      if result
        result.state.record_handoff
        memory.save(result, current: current, agent_id: @agent.id)
      end
      mark_handed_off
      @run.finish!('handed_off', reason: code, reply_message_id: reply.id, **run_numbers(result))
    end
    log_run
    AiAgents::CaptureKnowledgeGapJob.perform_later(@run.id) if @run.status == 'handed_off' && @run.evidence['gap_reason'].present?
  end

  def commit_with_current_memory(result)
    AiAgents::ConversationLock.with(@conversation) do
      @conversation.account.with_lock('FOR KEY SHARE') do
        reason = configuration_change || conversation_moved_on
        next unless run_still_mine?
        next skip(reason, result) if reason

        memory.with_current do |current, unchanged|
          next skip('memory_updated', result) unless unchanged

          commit_with_live_knowledge(result) { yield current }
        end
      end
    end
  end

  def commit_with_live_knowledge(result, &)
    return if AiAgents::ExecutionEvidence.with_live_knowledge(@conversation.account_id, @evidence&.origins, &)

    @run.reload
    skip('knowledge_changed', result)
  end

  def handoff_note(reason, result)
    AiAgents::HandoffNote.new(agent: @agent, reason: reason, facts: result ? result.facts : memory.facts,
                              state: result ? result.state : memory.state, profile: memory.profile).text
  end

  def skip(reason, result)
    @run.finish!('skipped', reason: reason, **run_numbers(result))
  end

  def mark_handed_off
    attributes = (@conversation.additional_attributes || {}).merge(AiAgent::HANDOFF_ATTRIBUTE => true)
    @conversation.update!(additional_attributes: attributes, status: :open)
  end

  def run_numbers(result)
    return {} if result.nil?

    usage = result.usage
    { calls_count: usage[:calls], attempts: usage[:attempts], regenerations: usage[:regenerations],
      input_tokens: usage[:input_tokens], output_tokens: usage[:output_tokens], latency_ms: usage[:latency_ms],
      provider: usage[:provider], model: usage[:model], guard_codes: result.codes, evidence: @evidence.for_result(result) }
  end

  def create_message(content:, private: false)
    @conversation.messages.create!(
      account: @conversation.account, inbox: @conversation.inbox, message_type: :outgoing,
      private: private, content: content, content_attributes: { ai_agent_id: @agent.id }
    )
  end

  def filtered(text)
    AiAgents::EmojiFilter.apply(text, @agent.emoji_mode)
  end

  # Only the first job to record the delay writes the note.
  def note_delay
    run = AiAgentRun.claim(message: @message, agent: @agent, job_id: @job_id,
                           status: 'skipped', outcome_reason: 'delayed', finished_at: Time.current)
    create_message(content: I18n.t('ai_agents.delayed_note', name: @agent.name, locale: locale), private: true) if run
  end

  def memory
    @memory ||= AiAgents::ConversationMemory.new(@conversation)
  end

  # --- misc ------------------------------------------------------------------

  def reason_text(code)
    I18n.t("ai_agents.reasons.#{code}", locale: locale)
  end

  def log_failure(error)
    Rails.logger.warn("[AiAgent #{@agent.id}] provider error kind=#{error.kind} #{AiAgents::Redactor.call(error.message)}")
  end

  def log_run
    run = @run
    Rails.logger.info("[AiAgent #{@agent.id}] run=#{run.id} status=#{run.status} reason=#{run.outcome_reason} " \
                      "calls=#{run.calls_count} tokens=#{run.input_tokens}/#{run.output_tokens} " \
                      "latency_ms=#{run.latency_ms} guard=#{run.guard_codes.join(',')}")
  end

  def locale
    @conversation.account.locale.presence || I18n.default_locale
  end
end
