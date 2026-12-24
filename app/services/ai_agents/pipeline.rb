# The answering pipeline shared by the real agent and the simulator: build the
# context, ask the provider, validate the answer, ask again with the reasons
# when it fails (at most limits.max_regenerations times) and work out the new
# memory. It has no side effects besides the provider calls: the caller
# decides what to send and what to save (AiAgents::ConversationResponder for
# real conversations, AiAgents::Sandbox for the simulator).
#
# Provider failures: transient ones (timeout, rate limit, provider down) and an
# empty answer get one more attempt within limits.max_attempts and the
# processing deadline; a
# refused structured format moves the provider one format down for good
# (AiProviders::Capabilities). Anything else raises AiProviders::Completion::Error.
class AiAgents::Pipeline
  include AiAgents::ReplyRepair
  include AiAgents::Commerce::Turn

  Stopped = Class.new(StandardError)
  Result = Struct.new(:action, :reply, :handoff_reason, :codes, :parsed, :facts, :state, :changed_keys, :usage, :accepted_source_ids,
                      keyword_init: true) do
    def handoff?
      action == :handoff
    end

    # The customer only closed the subject: there is nothing to answer.
    def silent?
      action == :silent
    end

    def loop_limit_reached?(limits)
      state.no_progress >= limits.loop_limit
    end
  end

  MIN_TIME_LEFT = 5

  def initialize(agent:, config:, context:, facts:, state:, limits: agent.limits, message_id: nil, now: Time.current, # rubocop:disable Metrics/ParameterLists
                 completion_factory: AiProviders::Completion.method(:new), usage_run: nil, continue: nil)
    @agent = agent
    @config = config
    @context = context
    @completion_factory = completion_factory
    @facts = facts
    @state = state
    @limits = limits
    @budget = AiAgents::MonthlyBudget.new(usage_run) if usage_run
    @continue = continue
    @message_id = message_id
    @now = now
    @usage = { calls: 0, attempts: 0, regenerations: 0, input_tokens: 0, output_tokens: 0, latency_ms: 0,
               model: config.model, provider: config.provider }
    @codes = []
    @started = monotonic
  end

  def perform
    return perform_turn unless @budget

    @budget.reserve!(@config, @limits)
    perform_metered_turn
  end

  private

  def perform_metered_turn
    perform_turn
  ensure
    @budget.settle(@usage)
  end

  def perform_turn
    messages = @context.messages
    parsed = nil
    loop do
      response = ask(messages)
      parsed, verdict = evaluate(response.content)
      return conclude(parsed, verdict) if acceptable?(parsed, verdict)

      @codes |= codes = verdict ? verdict.codes : ['invalid_format']
      mended = mend(parsed, codes)
      return mended if mended
      break unless regenerate?

      @usage[:regenerations] += 1
      messages += AiAgents::Guard::Feedback.retry_messages(response.content, codes, written: written_about(parsed, codes))
    end
    salvage(parsed) || safe_handoff
  end

  # A handover whose text was refused gets another try too: the customer deserves a real
  # sentence instead of the ready-made one.
  def acceptable?(parsed, verdict)
    verdict && (parsed[:no_reply] || verdict.ok? || (parsed[:handoff] && !regenerate? && !forgetting?))
  end

  def evaluate(content)
    parsed = AiAgents::ResponseParser.parse(content)
    return unless parsed

    parsed = AiAgents::TeamPromise.apply(AiAgents::PersonRequest.apply(parsed, @context.customer_text))
    parsed = check_silence(parsed) if parsed[:no_reply]
    parsed = settle(keep_handover(parsed)) if parsed
    [parsed, parsed && guard.check(parsed)]
  end

  # Decided in the first draft, a handover stands in the second.
  def keep_handover(parsed)
    @handing ||= parsed[:handoff]
    @handing && !parsed[:no_reply] ? parsed.merge(handoff: true) : parsed
  end

  # The model may stay silent only right after a closing, and never to a question.
  def check_silence(parsed)
    return parsed if @context.returning && @context.customer_text.exclude?('?')

    parsed.merge(no_reply: false) if parsed[:reply].present?
  end

  def guard
    @guard ||= AiAgents::Guard.new(sources: @context.sources, rule_lines: @context.rule_lines, agent: @agent,
                                   facts: @facts, state: @state, recent_replies: @context.recent_replies,
                                   customer_text: @context.customer_text, said: @context.said)
  end

  def ask(messages)
    completion = @completion_factory.call(config: @config, timeout: request_timeout)
    attempts = 0
    begin
      raise Stopped if @continue && !@continue.call

      attempts += 1
      @usage[:calls] += 1
      @usage[:attempts] += 1
      response = completion.call(messages: messages, schema: AiAgents::ResponseParser::SCHEMA,
                                 max_output_tokens: @limits.max_output_tokens)
      record_usage(response)
      response
    rescue AiProviders::Completion::Error => e
      record_failed_usage(e)
      raise unless retry_call?(e, attempts, completion)

      completion = @completion_factory.call(config: @config, timeout: request_timeout) if e.kind == :unsupported_format
      retry
    end
  end

  def retry_call?(error, attempts, completion)
    return false if time_left < MIN_TIME_LEFT
    return false if attempts >= @limits.max_attempts
    return AiProviders::Capabilities.downgrade!(@config, completion.capabilities.structured).present? if error.kind == :unsupported_format
    return attempts < @limits.max_attempts if error.kind == :invalid_response

    transient_retry?(error, attempts)
  end

  # Waits are short on purpose: a long rate limit goes to the team instead.
  def transient_retry?(error, attempts)
    return false unless error.transient? && attempts < @limits.max_attempts
    return false if error.kind == :rate_limit && error.retry_after.to_i > 3

    sleep(error.kind == :rate_limit ? [error.retry_after.to_i, 1].max : 1) unless Rails.env.test?
    true
  end

  def record_usage(response)
    add_token_usage(response)
    @usage[:price_model_mismatch] = true if response.model != @config.model
    @usage[:latency_ms] += response.latency_ms
    @usage[:model] = response.model
  end

  # An empty answer is still billed: it counts toward the limits.
  def record_failed_usage(error)
    add_token_usage(error.usage.to_h)
  end

  def add_token_usage(usage)
    @usage[:tokens_incomplete] = true if usage[:input_tokens].nil? || usage[:output_tokens].nil?
    @usage[:input_tokens] += usage[:input_tokens].to_i
    @usage[:output_tokens] += usage[:output_tokens].to_i
    return if usage[:cached_input_tokens].nil?

    @usage[:cached_input_tokens] = @usage[:cached_input_tokens].to_i + usage[:cached_input_tokens]
  end

  def regenerate?
    @usage[:regenerations] < @limits.max_regenerations && time_left >= MIN_TIME_LEFT
  end

  def conclude(parsed, verdict)
    parsed[:no_reply] ? result(:silent, reply: nil, parsed: parsed) : finish(parsed, verdict)
  end

  def finish(parsed, verdict)
    @accepted_source_ids = parsed[:claims].pluck(:source).uniq & @context.sources.keys if verdict.ok? && verdict.reply.present?
    changed = @facts.apply(parsed[:facts], evidence: @context.customer_text, message_id: @message_id, now: @now)
    verdict.reply = with_calculation(parsed, worded(parsed, verdict.reply))
    @codes |= verdict.codes
    parsed = parsed.merge(reply: verdict.reply)
    record(parsed, changed)
    parsed[:handoff] ? hand_over(parsed, verdict, changed) : result(:reply, reply: verdict.reply, parsed: parsed, changed: changed)
  end

  def hand_over(parsed, verdict, changed)
    @state.record_handoff
    result(:handoff, reply: (verdict.reply.presence if verdict.ok?), reason: parsed[:handoff_reason].presence || 'pedido do modelo',
                     parsed: parsed, changed: changed)
  end

  def record(parsed, changed)
    @state.record_turn(parsed: parsed, changed: changed, codes: circling_codes, customer_repeated: @context.customer_repeated,
                       customer_text: @context.customer_text, now: @now)
  end

  def safe_handoff
    @state.record_handoff
    result(:handoff, reply: nil, reason: "a resposta do agente foi barrada na conferência: #{AiAgents::Guard::Feedback.summary(@codes)}")
  end

  def result(action, reply:, reason: nil, parsed: nil, changed: [])
    Result.new(action: action, reply: reply, handoff_reason: reason, codes: @codes, parsed: parsed, facts: @facts,
               state: @state, changed_keys: changed | @facts.requested_keys, usage: @usage, accepted_source_ids: @accepted_source_ids || [])
  end

  def request_timeout
    [@limits.request_timeout, time_left].min.clamp(1, @limits.request_timeout)
  end

  def time_left
    @limits.processing_deadline - (monotonic - @started)
  end

  def monotonic
    Process.clock_gettime(Process::CLOCK_MONOTONIC)
  end
end
