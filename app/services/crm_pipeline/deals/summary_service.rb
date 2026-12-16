class CrmPipeline::Deals::SummaryService
  pattr_initialize [:account!, { params: {}, account_user: nil }]

  # Computes every dashboard metric with database aggregates instead of walking
  # the paginated list on the client. Value metrics are scoped to a single
  # currency so totals never mix currencies; when an account has more than one,
  # the caller picks which one to view through the currency param.
  def perform
    scoped = currency_scope
    counts = normalize_status_keys(scoped.group(:status).count)
    values = normalize_status_keys(scoped.group(:status).sum(:value))

    build_summary(scoped, counts, values)
  end

  private

  # The returned hash mirrors the summary jbuilder key for key.
  def build_summary(scoped, counts, values)
    won_count = counts.fetch('won', 0)
    lost_count = counts.fetch('lost', 0)

    {
      currency: currency,
      mixed_currency: available_currencies.size > 1,
      available_currencies: available_currencies,
      total_count: counts.values.sum,
      open_count: counts.fetch('open', 0),
      won_count: won_count,
      lost_count: lost_count,
      win_rate: win_rate(won_count, lost_count),
      open_value: values.fetch('open', 0).to_f,
      won_value: values.fetch('won', 0).to_f,
      lost_value: values.fetch('lost', 0).to_f,
      weighted_value: weighted_value(scoped),
      average_value: average_value(scoped, counts.values.sum),
      stage_breakdown: stage_breakdown(scoped),
      assignee_breakdown: assignee_breakdown(scoped)
    }
  end

  def currency
    return @currency if defined?(@currency)

    @currency = params[:currency].presence&.to_s&.upcase || dominant_currency
  end

  def currency_scope
    filtered_scope.where(currency: currency)
  end

  def filtered_scope
    scope = account.deals.visible_to(account_user)
    scope = scope.where(pipeline_id: params[:pipeline_id]) if params[:pipeline_id].present?
    apply_period(scope)
  end

  def apply_period(scope)
    scope = scope.where(created_at: period_from..) if period_from
    scope = scope.where(created_at: ..period_to) if period_to
    scope
  end

  def period_from
    @period_from ||= parse_bound(params[:from], :beginning_of_day)
  end

  def period_to
    @period_to ||= parse_bound(params[:to], :end_of_day)
  end

  # The dates are days of the person looking at the report: read them in their
  # time zone (sent by the browser), so a deal created at 22:00 in Brazil counts
  # for that day and not for the next one in UTC.
  def parse_bound(value, boundary)
    return nil if value.blank?

    Date.parse(value.to_s).in_time_zone(period_zone).public_send(boundary)
  rescue Date::Error
    nil
  end

  def period_zone
    ActiveSupport::TimeZone[params[:timezone].to_s] || Time.zone
  end

  def available_currencies
    @available_currencies ||= filtered_scope.where.not(currency: nil).distinct.pluck(:currency)
  end

  def dominant_currency
    filtered_scope.where.not(currency: nil).group(:currency).count.max_by { |_value, count| count }&.first
  end

  # Enum-backed columns come back as integers or as labels depending on the
  # query, so normalize every key to the label the API contract uses.
  def normalize_status_keys(hash)
    hash.transform_keys { |key| key.is_a?(Integer) ? Deal.statuses.key(key) : key.to_s }
  end

  def win_rate(won_count, lost_count)
    closed_count = won_count + lost_count
    return 0.0 if closed_count.zero?

    won_count.to_f / closed_count * 100
  end

  # Only open deals carry a meaningful probability; closed deals keep the
  # probability they had while open, so including them would double-count the
  # revenue already reported by won/lost values.
  def weighted_value(scope)
    scope.where(status: :open).group(:probability).sum(:value).sum do |probability, value|
      value.to_f * (probability.to_i / 100.0)
    end
  end

  def average_value(scope, total_count)
    return 0.0 if total_count.zero?

    scope.sum(:value).to_f / total_count
  end

  def stage_breakdown(scope)
    counts = scope.group(:pipeline_stage_id).count
    values = scope.group(:pipeline_stage_id).sum(:value)

    rows = counts.map do |stage_id, count|
      { pipeline_stage_id: stage_id, count: count, value: values.fetch(stage_id, 0).to_f }
    end

    rows.sort_by { |row| -row[:value] }
  end

  def assignee_breakdown(scope)
    counts = scope.group(:assignee_id).count
    values = scope.group(:assignee_id).sum(:value)
    names = account.users.where(id: counts.keys.compact).pluck(:id, :name).to_h

    rows = counts.map do |assignee_id, count|
      { assignee_id: assignee_id, assignee_name: names[assignee_id], count: count, value: values.fetch(assignee_id, 0).to_f }
    end

    rows.sort_by { |row| -row[:value] }
  end
end
