# Aggregates CRM deal metrics in the database for the dashboard. Monetary values
# are never summed across currencies: they are always bucketed per currency so a
# value can only ever be read alongside its own currency.
class CrmPipeline::Deals::MetricsService
  pattr_initialize [:account!, :pipeline_id, :from, :to]

  # Deals stored without a currency are reported under this key, mirroring the
  # dashboard's existing DEFAULT_DEAL_CURRENCY fallback.
  DEFAULT_CURRENCY = 'USD'.freeze

  def perform
    {
      summary: summary,
      currency_breakdown: currency_breakdown,
      stage_breakdown: stage_breakdown,
      assignee_breakdown: assignee_breakdown
    }
  end

  private

  # Resolved through the account so a foreign pipeline id raises RecordNotFound
  # (rendered as 404) instead of leaking another tenant's deals.
  def pipeline
    @pipeline ||= account.pipelines.find(pipeline_id) if pipeline_id.present?
  end

  # The single scoped relation every aggregation below reads from. Filters are
  # applied in the database so the summaries never load deal rows into Ruby.
  def deals
    @deals ||= begin
      scope = account.deals
      scope = scope.where(pipeline: pipeline) if pipeline
      scope = scope.where(created_at: from.beginning_of_day..) if from
      scope = scope.where(created_at: ...to.next_day.beginning_of_day) if to
      scope
    end
  end

  def summary
    won = status_counts.fetch('won', 0)
    lost = status_counts.fetch('lost', 0)
    closed = won + lost

    {
      total: status_counts.values.sum,
      open_count: status_counts.fetch('open', 0),
      won_count: won,
      lost_count: lost,
      # Same business rule as the previous client-side helper: closed deals are
      # the denominator, and an empty closed set yields 0.0 instead of NaN.
      win_rate: closed.zero? ? 0.0 : won.fdiv(closed) * 100
    }
  end

  # Value aggregates per currency, ordered by total value so the largest bucket
  # is first. `average_value` lives here rather than in the summary because it is
  # monetary and must not mix currencies.
  def currency_breakdown
    currencies.sort_by { |currency| [-currency_totals.fetch(currency, 0), currency] }.map do |currency|
      count = currency_counts.fetch(currency, 0)
      {
        currency: currency,
        open_value: status_currency_values.dig('open', currency) || 0,
        won_value: status_currency_values.dig('won', currency) || 0,
        lost_value: status_currency_values.dig('lost', currency) || 0,
        weighted_value: weighted_values.fetch(currency, 0),
        average_value: count.zero? ? 0 : currency_totals.fetch(currency, 0) / count
      }
    end
  end

  # Every stage in scope, including empty ones with a zero count. Stages from
  # different pipelines are keyed by id (never merged by name), so equal names in
  # separate pipelines stay distinct.
  def stage_breakdown
    counts = deals.group(:pipeline_stage_id).count
    stages.map do |stage|
      {
        stage: stage,
        count: counts.fetch(stage.id, 0),
        values: currency_values_for(stage_currency_values.fetch(stage.id, {}))
      }
    end
  end

  # Deals grouped by owner, plus the unassigned bucket. Ordered by deal count
  # (desc), then name, with unassigned last so the list is stable and readable.
  def assignee_breakdown
    counts = deals.group(:assignee_id).count
    names = assignee_names(counts.keys.compact)

    rows = counts.map do |assignee_id, count|
      {
        id: assignee_id,
        name: assignee_id ? names[assignee_id] : nil,
        count: count,
        values: currency_values_for(assignee_currency_values.fetch(assignee_id, {}))
      }
    end
    rows.sort_by { |row| [row[:id].nil? ? 1 : 0, -row[:count], row[:name].to_s] }
  end

  def stages
    @stages ||= begin
      scope = PipelineStage.where(account: account)
      scope = scope.where(pipeline: pipeline) if pipeline
      scope.order(:pipeline_id, :position, :id).to_a
    end
  end

  def status_key(value)
    Deal.statuses.key(value) || value.to_s
  end

  def normalize_currency(currency)
    currency.presence || DEFAULT_CURRENCY
  end

  def status_counts
    @status_counts ||= deals.group(:status).count.each_with_object({}) do |(status, count), memo|
      memo[status_key(status)] = (memo[status_key(status)] || 0) + count
    end
  end

  # { status => { currency => value } }
  def status_currency_values
    @status_currency_values ||= begin
      result = Hash.new { |hash, key| hash[key] = Hash.new(0) }
      deals.group(:status, :currency).sum(:value).each do |(status, currency), value|
        result[status_key(status)][normalize_currency(currency)] += value
      end
      result
    end
  end

  def currency_counts
    @currency_counts ||= deals.group(:currency).count.each_with_object(Hash.new(0)) do |(currency, count), memo|
      memo[normalize_currency(currency)] += count
    end
  end

  def currency_totals
    @currency_totals ||= status_currency_values.each_with_object(Hash.new(0)) do |(_, by_currency), memo|
      by_currency.each { |currency, value| memo[currency] += value }
    end
  end

  def currencies
    (currency_counts.keys | currency_totals.keys)
  end

  # `value * probability / 100` for open deals. Probability nil contributes 0:
  # the product is NULL and SUM ignores it, matching the client-side helper.
  # Built from Arel nodes so no raw SQL string reaches the query.
  def weighted_values
    @weighted_values ||= begin
      open_deals = deals.where(status: :open)
      open_deals.group(:currency).sum(weighted_expression).each_with_object(Hash.new(0)) do |(currency, value), memo|
        memo[normalize_currency(currency)] += value
      end
    end
  end

  def weighted_expression
    table = Deal.arel_table
    product = Arel::Nodes::Multiplication.new(table[:value], table[:probability])
    Arel::Nodes::Division.new(product, Arel::Nodes.build_quoted(100))
  end

  # { stage_id => { currency => value } }
  def stage_currency_values
    @stage_currency_values ||= grouped_currency_values(:pipeline_stage_id)
  end

  # { assignee_id => { currency => value } }
  def assignee_currency_values
    @assignee_currency_values ||= grouped_currency_values(:assignee_id)
  end

  def grouped_currency_values(column)
    result = Hash.new { |hash, key| hash[key] = Hash.new(0) }
    deals.group(column, :currency).sum(:value).each do |(key, currency), value|
      result[key][normalize_currency(currency)] += value
    end
    result
  end

  def currency_values_for(by_currency)
    by_currency.sort.map { |currency, value| { currency: currency, value: value } }
  end

  def assignee_names(ids)
    return {} if ids.empty?

    account.users.where(id: ids).pluck(:id, :name).to_h
  end
end
