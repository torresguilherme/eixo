class AiAgents::ActivityQuery
  class InvalidFilter < StandardError; end

  PAGE_SIZE = 25
  MAX_DAYS = 90
  EVENTS = %w[rewritten blocked handed_off failed limit skipped knowledge_changed].freeze
  LIMIT_REASONS = %w[limit_account limit_conversation monthly_calls monthly_tokens monthly_amount monthly_price_unknown].freeze

  def initialize(scope, filters)
    @scope = scope
    @filters = filters
  end

  def page
    scope = @scope.since(integer(:days, range: 1..MAX_DAYS, default: 30).days.ago)
    cursor = integer(:before, range: 1..)
    scope = scope.where(id: ...cursor) if cursor
    scope = scope.where(attributes)
    scope = filter_event(scope) if @filters[:event].present?
    scope.order(id: :desc).limit(PAGE_SIZE + 1).includes(:inbox, :ai_agent_version).to_a
  end

  private

  def attributes
    {
      inbox_id: integer(:inbox_id, range: 1..),
      ai_agent_version_id: integer(:version_id, range: 1..),
      provider: choice(:provider, AiProviders::Catalog.ids),
      status: choice(:status, AiAgentRun::STATUSES)
    }.compact
  end

  def filter_event(scope)
    case choice(:event, EVENTS)
    when 'rewritten' then scope.where(regenerations: 1..)
    when 'blocked' then scope.where(status: %w[handed_off failed]).where.not(guard_codes: [])
    when 'handed_off', 'skipped' then scope.where(status: @filters[:event])
    when 'failed' then scope.where(AiAgentRun.arel_table[:outcome_reason].matches('provider%'))
    when 'limit' then scope.where(outcome_reason: LIMIT_REASONS)
    when 'knowledge_changed' then scope.where(outcome_reason: 'knowledge_changed')
    end
  end

  def choice(key, choices)
    value = @filters[key]
    return if value.blank?
    raise InvalidFilter unless choices.include?(value)

    value
  end

  def integer(key, range:, default: nil)
    return default if @filters[key].blank?

    value = Integer(@filters[key].to_s, 10, exception: false)
    raise InvalidFilter unless value && range.cover?(value)

    value
  end
end
