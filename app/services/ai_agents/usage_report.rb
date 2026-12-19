class AiAgents::UsageReport
  InvalidFilter = Class.new(StandardError)
  DIMENSIONS = %i[provider model sandbox suggestion estimated_currency].freeze
  SUMS = %i[calls_count input_tokens output_tokens cached_input_tokens attempts regenerations estimated_cost].freeze
  LIMIT = 100

  def initialize(account, filters)
    @account = account
    @filters = filters
  end

  def rows
    scope.group(*DIMENSIONS).select(*DIMENSIONS, *totals, *counts)
         .order(table[:calls_count].sum.desc).limit(LIMIT).map { |row| row.attributes.except('id') }
  end

  private

  def table
    AiAgentRun.arel_table
  end

  def totals
    measured_latency = Arel::Nodes::Case.new.when(table[:latency_ms].gt(0)).then(table[:latency_ms])
    average = Arel::Nodes::NamedFunction.new('AVG', [measured_latency]).as('average_latency_ms')
    SUMS.map { |name| table[name].sum.as(name.to_s) } << average
  end

  def counts
    [table[:id].count.as('runs'), table[:estimated_cost].count.as('priced_runs'),
     conditional_count(failure, 'failures'),
     conditional_count(table[:tokens_incomplete].eq(true), 'incomplete_runs'),
     conditional_count(table[:calls_count].gt(0), 'started_runs')]
  end

  def failure
    provider_handoff = table[:status].eq('handed_off').and(table[:outcome_reason].matches('provider!_%', '!', true))
    table[:status].eq('failed').or(provider_handoff)
  end

  def conditional_count(condition, name)
    Arel::Nodes::Case.new.when(condition).then(1).else(0).sum.as(name)
  end

  def scope
    rows = AiAgentRun.where(account_id: @account.id).since(days.days.ago)
    rows = rows.where(ai_agent_id: @account.ai_agents.find(@filters[:agent_id]).id) if @filters[:agent_id].present?
    rows = rows.where(inbox_id: @account.inboxes.find(@filters[:inbox_id]).id) if @filters[:inbox_id].present?
    rows.where(@filters.slice(:provider, :model).compact_blank).where(execution_type)
  end

  def days
    value = Integer(@filters.fetch(:days, 30), exception: false)
    return value if value&.in?(1..90)

    raise InvalidFilter
  end

  def execution_type
    case @filters[:type].presence
    when nil then {}
    when 'automatic' then { sandbox: false, suggestion: false }
    when 'suggestion' then { sandbox: false, suggestion: true }
    when 'laboratory' then { sandbox: true }
    else raise InvalidFilter
    end
  end
end
