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
  HISTORY_FETCH = 40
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

    @run = AiAgentRun.claim(message: @message, agent: @agent, job_id: @job_id)
    return if @run.nil?

    limit = @agent.limits.exceeded(account_id: @conversation.account_id, conversation_id: @conversation.id)
    return commit_handoff(nil, reason_text(limit), limit) if limit

    answer
  end

  def should_answer?
    customer_message? && on_duty? && agent_owns_conversation? && latest_customer_message?
  end

  private

  def answer
    config = AiProviders::Config.for(@conversation.account)
    return commit_handoff(nil, I18n.t('ai_agents.errors.missing_api_key', locale: locale), 'missing_api_key') if config.nil?

    deliver(run_pipeline(config))
  rescue AiProviders::Completion::Error => e
    log_failure(e)
    commit_handoff(nil, reason_text("provider_#{e.kind == :auth ? 'auth' : 'failed'}"), "provider_#{e.kind}")
  end

  def deliver(result)
    return commit_handoff(nil, reason_text('no_progress'), 'no_progress', result) if result.state.no_progress >= @agent.limits.loop_limit
    return commit_handoff(result.reply, result.handoff_reason, 'model_handoff', result) if result.handoff?

    commit_reply(result)
  end

  def run_pipeline(config)
    context = AiAgents::ContextBuilder.new(agent: @agent, history: history, facts: memory.facts, state: memory.state,
                                           profile: memory.profile).build
    release_connection
    AiAgents::Pipeline.new(agent: @agent, config: config, context: context, facts: memory.facts, state: memory.state,
                           message_id: @message.id).perform
  end

  # --- checks --------------------------------------------------------------

  def on_duty?
    @channel.present? && @channel.answering_now?
  end

  def customer_message?
    @message.incoming? && !@message.private?
  end

  def agent_owns_conversation?
    (@conversation.open? || @conversation.pending?) && !handed_off? && !team_replied?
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

  # Re-run under the lock, right before sending.
  def still_ours?
    return 'run_taken_over' unless run_still_mine?
    return 'agent_stopped' unless @channel.still_answering?

    conversation_moved_on
  end

  def conversation_moved_on
    return 'newer_message' unless latest_customer_message?
    return 'team_replied' if team_replied?
    return 'handed_off' if handed_off?

    'conversation_closed' unless @conversation.open? || @conversation.pending?
  end

  def run_still_mine?
    @run.reload
    @run.running? && @run.claimed_by == @job_id
  end

  # --- commit ----------------------------------------------------------------

  def commit_reply(result)
    AiAgents::ConversationLock.with(@conversation) do
      reason = still_ours?
      next skip(reason, result) if reason

      reply = create_message(content: filtered(result.reply))
      memory.save(result)
      @run.finish!('sent', **run_numbers(result), reply_message_id: reply.id)
    end
    log_run
  end

  def commit_handoff(text, reason, code, result = nil)
    AiAgents::ConversationLock.with(@conversation) do
      skip_reason = still_ours?
      next skip(skip_reason, result) if skip_reason

      reply = create_message(content: filtered(text.presence || @agent.handoff_text))
      create_message(content: handoff_note(reason, result), private: true)
      if result
        result.state.record_handoff
        memory.save(result)
      end
      mark_handed_off
      @run.finish!('handed_off', reason: code, reply_message_id: reply.id, **run_numbers(result))
    end
    log_run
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
      provider: usage[:provider], model: usage[:model], guard_codes: result.codes }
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

  # --- memory and context -----------------------------------------------------

  # Automatic template messages (e-mail capture forms, CSAT) are left out:
  # they are not part of the dialogue and only confuse the model.
  def history
    @conversation.messages
                 .where(private: false, message_type: %i[incoming outgoing])
                 .reorder(created_at: :desc, id: :desc).limit(HISTORY_FETCH)
                 .includes(:attachments).to_a.reverse
                 .filter_map { |message| history_entry(message) }
  end

  def history_entry(message)
    text = message.content.presence || attachment_text(message)
    return if text.blank?

    { role: message.incoming? ? 'user' : 'assistant', content: text, at: message.created_at }
  end

  def attachment_text(message)
    return if message.attachments.empty?

    I18n.t('ai_agents.attachment', type: message.attachments.first.file_type, locale: locale)
  end

  def memory
    @memory ||= AiAgents::ConversationMemory.new(@conversation)
  end

  # --- misc ------------------------------------------------------------------

  # Give the connection back while the provider thinks (seconds). Not inside a
  # transaction, so tests and callers that wrap this in one keep theirs.
  def release_connection
    return if ActiveRecord::Base.connection.transaction_open?

    ActiveRecord::Base.connection_pool.release_connection
  end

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
