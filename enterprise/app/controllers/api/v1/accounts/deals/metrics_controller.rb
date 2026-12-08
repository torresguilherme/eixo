class Api::V1::Accounts::Deals::MetricsController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CrmPipelineFeatureGate
  include Concerns::CrmPipelineErrorHandler

  before_action :authorize_metrics
  before_action :parse_period

  def show
    @metrics = CrmPipeline::Deals::MetricsService.new(
      account: Current.account,
      pipeline_id: params[:pipeline_id],
      from: @from,
      to: @to
    ).perform
  end

  private

  # Metrics read Deals, so they reuse the Deal listing policy (admin or agent).
  def authorize_metrics
    check_authorization(Deal)
  end

  def parse_period
    @from = parse_date(params[:from])
    @to = parse_date(params[:to])
  rescue Date::Error
    render_could_not_create_error(I18n.t('errors.crm_pipeline.invalid_period'))
  end

  def parse_date(value)
    return nil if value.blank?

    Date.iso8601(value)
  end
end
