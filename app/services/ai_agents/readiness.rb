# Whether an agent can answer a customer right now and, when it cannot, why. The one
# answer every screen shows, from the same checks the executor makes
# (AiAgents::ConversationResponder and AiAgents::SuggestionRequest).
#
# state: "answering" or "suggesting" when at least one channel works now; a blocker that
#   stops the agent everywhere; or, with no blocker, the reason its channels are quiet.
# blockers: everything that stops the agent, the one to solve first at the top.
# channels: [{ id:, state: }], each channel as if the blockers were solved.
class AiAgents::Readiness
  CHANNEL_STATES = %w[answering suggesting waiting_hours no_hours channel_off].freeze

  # One instance serves every agent of the company: what they share is read once.
  def initialize(account)
    @account = account
  end

  def for(agent)
    channels = agent.channels.sort_by(&:id).map { |channel| { id: channel.id, state: channel_state(channel) } }
    blockers = blockers_for(agent, channels)
    { state: blockers.first || channels.pluck(:state).min_by { |state| CHANNEL_STATES.index(state) }, blockers: blockers, channels: channels }
  end

  def config
    return @config if defined?(@config)

    @config = AiProviders::Config.for(@account)
  end

  # The monthly budget that would refuse the next call, of the company or of the agent.
  def budget_reason(agent)
    AiAgents::MonthlyBudget.limit_reason(usage_periods[AiUsagePeriod::ACCOUNT_SCOPE], AiAccountSetting.for(@account).monthly_budget, quote) ||
      AiAgents::MonthlyBudget.limit_reason(usage_periods[agent.id], agent.monthly_budget, quote)
  end

  private

  def blockers_for(agent, channels)
    [
      ('unpublished' unless published_ids.include?(agent.id)),
      ('agent_off' unless agent.enabled?),
      ('company_paused' if paused?),
      ('no_channel' if channels.empty?),
      provider_blocker,
      budget_reason(agent),
      agent.limits.exceeded(account_id: @account.id)
    ].compact
  end

  # Mirrors AiAgentChannel#on_schedule?. "Outside business hours" on an inbox without
  # business hours is never outside them, so the agent would stay quiet for good.
  def channel_state(channel)
    return 'channel_off' if channel.mode == 'off'
    return channel.answers? ? 'answering' : 'suggesting' if channel.on_schedule?

    channel.inbox.working_hours_enabled? ? 'waiting_hours' : 'no_hours'
  end

  # A refused key stops every answer until it is changed, unlike a timeout.
  def provider_blocker
    return 'no_provider' if config.nil?

    'provider_refused' if last_call_refused?
  end

  def last_call_refused?
    return @last_call_refused if defined?(@last_call_refused)

    runs = AiAgentRun.where(account_id: @account.id).since(provider_changed_at)
                     .where(status: %w[sent suggested handed_off failed]).where.not(calls_count: 0)
    refused = AiAgentRun.where(account_id: @account.id, outcome_reason: 'provider_auth').since(provider_changed_at).maximum(:id)
    @last_call_refused = refused.present? && refused >= runs.where.not(outcome_reason: 'provider_auth')
                                                            .or(runs.where(outcome_reason: nil)).maximum(:id).to_i
  end

  def provider_changed_at
    @account.hooks.where(app_id: [AiProviders::Config::APP_ID, 'openai'], status: 'enabled').maximum(:updated_at)
  end

  def paused?
    return @paused if defined?(@paused)

    @paused = AiAccountSetting.paused?(@account.id)
  end

  def published_ids
    @published_ids ||= AiAgentVersion.where(account_id: @account.id, status: 'published').pluck(:ai_agent_id).to_set
  end

  def usage_periods
    @usage_periods ||= AiUsagePeriod.where(account_id: @account.id, month: AiUsagePeriod.month_at).index_by(&:agent_scope)
  end

  def quote
    @quote ||= begin
      price = AiUsagePrice.current(@account.id, config) if config
      { 'currency' => price&.currency, 'unpriced' => price ? 0 : 1 }
    end
  end
end
