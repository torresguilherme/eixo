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
  Stopped = Class.new(StandardError)
  Result = Struct.new(:action, :reply, :handoff_reason, :codes, :parsed, :facts, :state, :changed_keys, :usage, :accepted_source_ids,
                      keyword_init: true) do
    def handoff?
      action == :handoff
    end

    def loop_limit_reached?(limits)
      state.no_progress >= limits.loop_limit
    end
  end

  FEEDBACK = {
    'invalid_format' => 'a resposta não veio no formato JSON pedido',
    'price_mismatch' => 'um preço não corresponde ao produto citado na lista',
    'availability_mismatch' => 'a disponibilidade informada não confere com a lista',
    'unverified_claim' => 'uma informação não está na fonte citada',
    'unverified_amount' => 'um valor em dinheiro não corresponde a um produto da lista',
    'unverified_time' => 'um horário não está nas informações da empresa',
    'unverified_deadline' => 'um prazo não está nas informações da empresa',
    'unverified_discount' => 'um desconto ou percentual não está nas informações da empresa',
    'unverified_condition' => 'promete uma condição (desconto, brinde, parcelas, garantia, troca) que a empresa não informou',
    'payment_claim' => 'diz que um pagamento foi confirmado; você não confirma pagamentos',
    'action_claim' => 'diz que você executou uma ação; você não executa ações',
    'prompt_leak' => 'revela as suas instruções',
    'impersonation' => 'diz que você é uma pessoa',
    'repeated_reply' => 'repete uma resposta anterior',
    'repeated_intro' => 'se apresenta de novo',
    'asks_known' => 'pergunta algo que o cliente já informou',
    'repeated_ask' => 'pergunta de novo algo que o cliente deixou sem resposta; siga o atendimento sem perguntar isso agora',
    'personal_before_answer' => 'pede dados pessoais sem responder ao que o cliente perguntou; responda primeiro',
    'unverified_attribute' => 'afirma uma característica, quantidade ou medida de um produto que não está na ' \
                              'informação dele; diga que não tem essa informação e que a equipe confirma',
    'unverified_coverage' => 'afirma atender ou entregar num local que a empresa não informou; diga que a equipe confirma'
  }.freeze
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
    loop do
      response = ask(messages)
      parsed, verdict = evaluate(response.content)
      return finish(parsed, verdict) if verdict && (parsed[:handoff] || verdict.ok?)

      codes = verdict&.codes || ['invalid_format']
      @codes |= codes
      break unless regenerate?

      @usage[:regenerations] += 1
      messages += retry_messages(response.content, codes)
    end
    safe_handoff
  end

  def evaluate(content)
    parsed = AiAgents::ResponseParser.parse(content)
    [parsed, parsed && guard.check(parsed)]
  end

  def guard
    @guard ||= AiAgents::Guard.new(sources: @context.sources, rule_lines: @context.rule_lines, agent: @agent,
                                   facts: @facts, state: @state, recent_replies: @context.recent_replies,
                                   customer_text: @context.customer_text)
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

  def retry_messages(previous, codes)
    reasons = codes.filter_map { |code| FEEDBACK[code] }.uniq
    [{ role: 'assistant', content: previous.to_s.truncate(2000) },
     { role: 'system', content: "O sistema recusou essa resposta porque #{reasons.join('; ')}. Escreva outra resposta, " \
                                'no mesmo formato JSON, corrigindo isso e mantendo a parte que puder responder com segurança. ' \
                                'Uma pergunta repetida pode ser omitida sem transferir. Se faltar informação, ' \
                                'explique o que a equipe precisa confirmar.' }]
  end

  def finish(parsed, verdict)
    @accepted_source_ids = parsed[:claims].pluck(:source).uniq & @context.sources.keys if verdict.ok? && verdict.reply.present?
    changed = @facts.apply(parsed[:facts], evidence: @context.customer_text, message_id: @message_id, now: @now)
    @codes |= verdict.codes
    @state.record_turn(parsed: parsed, changed: changed, codes: @codes, customer_repeated: @context.customer_repeated, now: @now)
    if parsed[:handoff]
      @state.record_handoff
      reply = verdict.ok? ? verdict.reply.presence : nil
      return result(:handoff, reply: reply, reason: parsed[:handoff_reason].presence || 'pedido do modelo', parsed: parsed,
                              changed: changed)
    end
    result(:reply, reply: verdict.reply, parsed: parsed, changed: changed)
  end

  def safe_handoff
    @state.record_handoff
    result(:handoff, reply: nil, reason: "resposta não passou na validação (#{@codes.join(', ')})")
  end

  def result(action, reply:, reason: nil, parsed: nil, changed: [])
    Result.new(action: action, reply: reply, handoff_reason: reason, codes: @codes, parsed: parsed, facts: @facts,
               state: @state, changed_keys: changed, usage: @usage, accepted_source_ids: @accepted_source_ids || [])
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
