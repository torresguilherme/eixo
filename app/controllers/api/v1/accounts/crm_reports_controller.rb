class Api::V1::Accounts::CrmReportsController < Api::V1::Accounts::BaseController
  include CrmPipelineFeatureGate

  MAX_RANGE = 1.year

  before_action -> { check_authorization(:crm_report) }

  def show
    range = report_range
    return render_could_not_create_error(I18n.t('errors.crm_pipeline.invalid_date_range')) if range.nil?

    pipeline = report_pipeline
    return render json: { payload: nil } if pipeline.nil?

    report = CrmPipeline::Reports::SalesService.new(account: Current.account, pipeline: pipeline, range: range,
                                                    account_user: Current.account_user)
    render json: { payload: report.perform }
  end

  private

  def report_pipeline
    pipelines = Current.account.pipelines
    return pipelines.find(params[:pipeline_id]) if params[:pipeline_id].present?

    pipelines.find_by(is_default: true) || pipelines.ordered.first
  end

  # Defaults to the current month. Dates are whole days in the account's time zone.
  def report_range
    since = parse_date(params[:since]) || Time.zone.today.beginning_of_month
    till = parse_date(params[:until]) || Time.zone.today.end_of_month
    return unless valid_range?(since, till)

    since.beginning_of_day..till.end_of_day
  rescue Date::Error
    nil
  end

  def valid_range?(since, till)
    since <= till && till - since <= MAX_RANGE.in_days
  end

  def parse_date(value)
    Date.iso8601(value.to_s).in_time_zone.to_date if value.present?
  end
end
