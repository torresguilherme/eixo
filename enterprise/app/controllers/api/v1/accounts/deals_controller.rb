class Api::V1::Accounts::DealsController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CrmPipelineFeatureGate
  include Concerns::CrmPipelineErrorHandler

  RESULTS_PER_PAGE = 25
  FILTERABLE_PARAMS = %i[pipeline_id pipeline_stage_id status assignee_id contact_id].freeze

  before_action :check_authorization
  before_action :fetch_deal, only: [:show, :update, :destroy, :move, :close, :reopen]

  def index
    @current_page = params[:page] || 1
    @deals = fetch_deals
    @deals_count = @deals.total_count
  end

  def show; end

  def create
    @deal = CrmPipeline::Deals::CreateService.new(account: Current.account, params: permitted_params).perform
  end

  def update
    @deal = CrmPipeline::Deals::UpdateService.new(deal: @deal, params: permitted_params).perform
  end

  def destroy
    @deal.destroy!
    head :ok
  end

  def move
    return render_could_not_create_error(I18n.t('errors.crm_pipeline.pipeline_stage_id_required')) if params[:pipeline_stage_id].blank?

    @deal = CrmPipeline::Deals::MoveStageService.new(
      deal: @deal,
      stage_id: params[:pipeline_stage_id],
      user: Current.user,
      note: params[:note],
      lost_reason_id: params[:lost_reason_id]
    ).perform
    render :show
  end

  def close
    return render_could_not_create_error(I18n.t('errors.crm_pipeline.status_must_be_won_or_lost')) unless closable_status?

    @deal = CrmPipeline::Deals::CloseService.new(
      deal: @deal,
      status: params[:status],
      user: Current.user,
      note: params[:note],
      lost_reason_id: params[:lost_reason_id]
    ).perform
    render :show
  end

  def reopen
    @deal = CrmPipeline::Deals::ReopenService.new(
      deal: @deal,
      pipeline_stage_id: params[:pipeline_stage_id],
      user: Current.user,
      note: params[:note]
    ).perform
    render :show
  end

  private

  def fetch_deals
    filter_deals(base_deals).page(@current_page).per(RESULTS_PER_PAGE)
  end

  def base_deals
    Current.account.deals.ordered.includes(:pipeline, :pipeline_stage, :contact, :company, :assignee, :lost_reason)
  end

  # Optional filters are applied only when present, keeping the listing scoped to
  # the current account regardless of which filters the client sends.
  def filter_deals(deals)
    FILTERABLE_PARAMS.reduce(deals) do |scope, key|
      params[key].present? ? scope.where(key => params[key]) : scope
    end
  end

  def closable_status?
    CrmPipeline::Deals::CloseService::CLOSE_STATUSES.include?(params[:status].to_s)
  end

  def fetch_deal
    @deal = Current.account.deals.find(params[:id])
  end

  def permitted_params
    params.require(:deal).permit(
      :name, :value, :currency, :probability, :expected_close_date, :loss_note, :position, :source,
      :pipeline_id, :pipeline_stage_id, :contact_id, :company_id, :assignee_id, :lost_reason_id,
      custom_attributes: {}
    )
  end
end
