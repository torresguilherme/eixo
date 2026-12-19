# The account row serializes account and agent reservations for the UTC month.
# The ledger includes in-flight ceilings until the corresponding run settles.
class AiAgents::MonthlyBudget
  class Denied < StandardError; end

  MILLION = 1_000_000
  RESERVATION_TIMEOUT = 5.minutes

  def initialize(run)
    @run = run
  end

  def reserve!(config, limits)
    month = AiUsagePeriod.month_at
    rates = AiUsagePrice.current(@run.account_id, config)&.rates
    ceiling = estimate_ceiling(limits, rates)
    claim = [@run.claimed_by, @run.started_at]
    with_periods(month) do |periods|
      @run.reload(lock: true)
      raise Denied, 'usage_already_reserved' if @run.usage_month || claim != [@run.claimed_by, @run.started_at]

      check_limits!(periods, ceiling)
      periods.each { |period| period.apply!(ceiling, 1) }
      @run.update!(usage_month: month, usage_reserved_at: Time.current,
                   usage_reservation: { 'ceiling' => ceiling, 'rates' => rates, 'model' => config.model })
    end
  end

  def settle(usage = nil)
    return unless @run.usage_reserved_at

    with_periods(@run.usage_month) do |periods|
      next unless @run.reload.usage_reserved_at

      reservation = @run.usage_reservation
      booked, cost = settlement(usage, reservation)
      periods.each do |period|
        period.apply!(reservation.fetch('ceiling'), -1)
        period.apply!(booked, 1)
      end
      @run.update!(**usage_attributes(usage), usage_reserved_at: nil, usage_reservation: nil, estimated_cost: cost,
                                              estimated_currency: (booked['currency'] if cost))
    end
  end

  def self.limit_reason(period, settings, proposed)
    totals = period&.totals || {}
    return 'monthly_calls' if exceeds?(totals.fetch('calls', 0), proposed.fetch('calls', 0), settings['calls'])
    return 'monthly_tokens' if exceeds?(totals.fetch('tokens', 0), proposed.fetch('tokens', 0), settings['tokens'])

    financial_limit(period, totals, settings, proposed) if settings['amount']
  end

  def self.financial_limit(period, totals, settings, proposed)
    currency = settings.fetch('currency')
    return 'monthly_price_unknown' unless priced_in_currency?(totals, proposed, currency)
    return 'monthly_amount' if exceeds?(period&.amount(currency) || 0, (proposed['amount'] || '0').to_d, settings['amount'].to_d)
  end

  def self.priced_in_currency?(totals, proposed, currency)
    return false if totals.fetch('unpriced', 0).positive? || proposed.fetch('unpriced', 0).positive?
    return false if proposed['currency'] && currency != proposed['currency']

    totals.fetch('amounts', {}).none? { |code, value| code != currency && value.to_d.positive? }
  end

  def self.exceeds?(used, extra, limit)
    limit && (extra.zero? ? used >= limit : used + extra > limit)
  end
  private_class_method :exceeds?, :financial_limit, :priced_in_currency?

  private

  def check_limits!(periods, ceiling)
    budgets = [AiAccountSetting.for(@run.account).monthly_budget, @run.ai_agent&.monthly_budget.to_h]
    periods.zip(budgets).each do |period, settings|
      reason = self.class.limit_reason(period, settings, ceiling)
      raise Denied, reason if reason
    end
  end

  def with_periods(month)
    AiUsagePeriod.transaction do
      account = AiUsagePeriod.for_scope(@run.account_id, month, AiUsagePeriod::ACCOUNT_SCOPE)
      account.lock!
      agent = AiUsagePeriod.for_scope(@run.account_id, month, @run.ai_agent_id) if @run.ai_agent_id
      yield [account, agent].compact
    end
  end

  def estimate_ceiling(limits, rates)
    calls = limits.max_attempts * (limits.max_regenerations + 1)
    input = calls * (limits.max_input_tokens + (limits.max_regenerations * limits.max_output_tokens) + 500)
    output = calls * limits.max_output_tokens
    estimate = cost_for(rates, input, output, 0)
    usage_totals(calls, input + output, rates, estimate)
  end

  def settlement(usage, reservation)
    ceiling = reservation.fetch('ceiling')
    return [ceiling, nil] unless usage

    rates = settlement_rates(usage, reservation)
    known_tokens = !usage[:tokens_incomplete]
    input = usage[:input_tokens].to_i
    output = usage[:output_tokens].to_i
    cached = usage[:cached_input_tokens].to_i
    cost = cost_for(rates, input, output, cached) if known_tokens
    booked_cost = cost || (ceiling.fetch('amount').to_d if rates)
    tokens = known_tokens ? input + output : [input + output, ceiling.fetch('tokens')].max
    [usage_totals(usage[:calls], tokens, rates, booked_cost), cost]
  end

  def settlement_rates(usage, reservation)
    reservation['rates'] if usage[:model] == reservation['model'] && !usage[:price_model_mismatch]
  end

  def usage_totals(calls, tokens, rates, cost)
    { 'calls' => calls, 'tokens' => tokens, 'unpriced' => (cost || calls.zero? ? 0 : 1),
      'currency' => rates&.fetch('currency'), 'amount' => cost&.to_s('F') }
  end

  def cost_for(rates, input, output, cached)
    return unless rates

    cached = [cached, input].min
    ((rates.fetch('input').to_d * (input - cached)) + (rates.fetch('cached').to_d * cached) + (rates.fetch('output').to_d * output)) / MILLION
  end

  def usage_attributes(usage)
    return expired_reservation_attributes unless usage

    { calls_count: usage[:calls], attempts: usage[:attempts], regenerations: usage[:regenerations], provider: usage[:provider],
      model: usage[:model], input_tokens: usage[:input_tokens], output_tokens: usage[:output_tokens],
      cached_input_tokens: usage[:cached_input_tokens], tokens_incomplete: usage[:tokens_incomplete] == true, latency_ms: usage[:latency_ms] }
  end

  def expired_reservation_attributes
    return { tokens_incomplete: true } unless @run.running?

    { tokens_incomplete: true, status: 'failed', outcome_reason: 'usage_reservation_expired', finished_at: Time.current }
  end
end
