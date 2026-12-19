class Api::V1::Accounts::AiUsageController < Api::V1::Accounts::BaseController
  before_action -> { authorize AiAgent, :index? }
  rescue_from AiAgents::UsageReport::InvalidFilter, with: :invalid_input

  RATE = /\A\d{1,9}(?:\.\d{1,6})?\z/

  def show
    report = AiAgents::UsageReport.new(Current.account, params.permit(:days, :agent_id, :inbox_id, :provider, :model, :type))
    render json: { rows: report.rows, account: period_status(account_setting, AiUsagePeriod::ACCOUNT_SCOPE),
                   agent: (period_status(agent, agent.id) if agent), prices: prices.order(effective_on: :desc, id: :desc).limit(50) }
  end

  def update
    attributes = { monthly_budget: params.expect(budget: AiMonthlyBudget::FIELDS).to_h }
    target = agent
    if target
      target.update!(attributes)
    else
      target = AiAccountSetting.update_for!(Current.account, attributes)
    end
    render json: { budget: target.monthly_budget }
  end

  def price
    attributes = params.expect(price: [:provider, :model, :currency, :effective_on, :input_price, :output_price, :cached_input_price]).to_h
    return invalid_input unless valid_rates?(attributes)

    input = prices.find_or_initialize_by(attributes.slice('provider', 'model', 'effective_on'))
    input.update!(attributes)
    render json: { price: input }
  end

  private

  def agent
    @agent ||= Current.account.ai_agents.find(params[:agent_id]) if params[:agent_id].present?
  end

  def account_setting
    @account_setting ||= AiAccountSetting.for(Current.account)
  end

  def prices
    AiUsagePrice.where(account_id: Current.account.id)
  end

  def valid_rates?(attributes)
    attrs = attributes.slice('input_price', 'output_price')
    cached = attributes['cached_input_price']
    attrs.size == 2 && attrs.values.all? { |value| value.is_a?(String) && value.match?(RATE) } &&
      (cached.nil? || (cached.is_a?(String) && cached.match?(RATE)))
  end

  def period_status(record, agent_scope)
    month = AiUsagePeriod.month_at
    period = AiUsagePeriod.find_by(account_id: Current.account.id, month: month, agent_scope: agent_scope)
    settings = record.monthly_budget
    { limits: settings, committed_and_reserved: period&.totals || {}, starts_on: month, renews_on: month.next_month,
      limit_reason: AiAgents::MonthlyBudget.limit_reason(period, settings, {}) }
  end

  def invalid_input
    render_could_not_create_error(I18n.t('ai_agents.usage.invalid_input'))
  end
end
