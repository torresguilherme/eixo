class Api::V1::Accounts::DealsController < Api::V1::Accounts::BaseController
  include CrmPipelineFeatureGate
  include CrmPipelineErrorHandler
  include FilterValues

  RESULTS_PER_PAGE = 25
  FILTERABLE_PARAMS = %i[pipeline_id pipeline_stage_id status assignee_id contact_id].freeze
  PERIOD_PARAMS = %i[from to].freeze

  filter_values :status, Deal::STATUSES.keys
  filter_values :assignment, %w[unassigned]
  filter_values :sort, Deal::LIST_ORDERS.keys

  before_action :check_authorization
  before_action :fetch_deal, only: [:show, :update, :destroy, :move, :close, :reopen, :timeline, :ai_summary]

  def index
    return render_invalid_filter_value if invalid_filter_value? || conflicting_assignment_filters?
    return render_invalid_period_error if invalid_period?
    return render_invalid_filter_value if attribute_filter && !attribute_filter.valid?

    @current_page = params[:page] || 1
    @deals = fetch_deals
    @deals_count = @deals.total_count
    @board_insights = CrmPipeline::Deals::BoardInsightsService.new(@deals).perform
  end

  # Server-side aggregation for the dashboard, replacing the old client-side
  # walk over the paginated list.
  def summary
    return render_invalid_period_error if invalid_period?

    @summary = CrmPipeline::Deals::SummaryService.new(
      account: Current.account, params: summary_params, account_user: Current.account_user
    ).perform
  end

  def show; end

  # Everything that happened around the deal in one list (see TimelineService).
  def timeline
    render json: { payload: CrmPipeline::Deals::TimelineService.new(deal: @deal, account_user: Current.account_user).perform }
  end

  # A short AI summary and next step, with the company's OpenAI key.
  def ai_summary
    render json: { payload: CrmPipeline::Deals::AiSummaryService.new(deal: @deal, account_user: Current.account_user).perform }
  rescue CrmPipeline::Deals::AiSummaryService::MissingApiKeyError
    render json: { error: 'missing_api_key' }, status: :unprocessable_entity
  rescue CrmPipeline::Deals::AiSummaryService::SummaryError => e
    Rails.logger.warn("[DealAiSummary] deal=#{@deal.id}: #{e.message}")
    render json: { error: 'failed' }, status: :unprocessable_entity
  end

  def create
    return render_could_not_create_error(I18n.t('errors.crm_pipeline.pipeline_stage_id_required')) if permitted_params[:pipeline_stage_id].blank?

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

  def reorder
    return render_could_not_create_error(I18n.t('errors.crm_pipeline.pipeline_stage_id_required')) if params[:pipeline_stage_id].blank?
    return render_could_not_create_error(I18n.t('errors.crm_pipeline.deal_ids_required')) if params[:deal_ids].blank?

    CrmPipeline::Deals::ReorderService.new(
      account: Current.account,
      stage_id: params[:pipeline_stage_id],
      deal_ids: params[:deal_ids].map(&:to_i)
    ).perform
    head :ok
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
    deals = filter_deals(base_deals)
    deals = deals.ordered_for_list(params[:sort]) if params[:sort].present?
    deals.page(@current_page).per(RESULTS_PER_PAGE)
  end

  def base_deals
    Current.account.deals.visible_to(Current.account_user).ordered.includes(:pipeline, :pipeline_stage, :contact, :company, :assignee, :lost_reason)
  end

  # Optional filters are applied only when present, keeping the listing scoped to
  # the current account regardless of which filters the client sends.
  def filter_deals(deals)
    deals = apply_attribute_filters(deals)
    deals = apply_period_filter(deals)
    deals = attribute_filter.apply(deals) if attribute_filter
    apply_search_filter(deals)
  end

  def attribute_filter
    return unless params.key?(:custom_field_id) || params.key?(:custom_field_value)

    @attribute_filter ||= CrmAttributeFilter.new(
      account: Current.account, attribute_model: :deal_attribute, id: params[:custom_field_id], value: params[:custom_field_value]
    )
  end

  def apply_attribute_filters(deals)
    deals = deals.where(assignee_id: nil) if params[:assignment] == 'unassigned'
    FILTERABLE_PARAMS.reduce(deals) do |scope, key|
      params[key].present? ? scope.where(key => params[key]) : scope
    end
  end

  def conflicting_assignment_filters?
    params[:assignment].present? && params[:assignee_id].present?
  end

  def apply_period_filter(deals)
    deals = deals.where(created_at: period_from..) if period_from
    deals = deals.where(created_at: ..period_to) if period_to
    deals
  end

  # Free-text search across the deal, its contact and its company. ILIKE keeps
  # it case-insensitive while sanitize_sql_like neutralizes SQL wildcards.
  def apply_search_filter(deals)
    query = params[:q].to_s.strip
    return deals if query.blank?

    pattern = "%#{ActiveRecord::Base.sanitize_sql_like(query)}%"
    conditions = [Deal.arel_table[:name], Contact.arel_table[:name], Contact.arel_table[:email], Company.arel_table[:name]].map do |column|
      Arel::Nodes::InfixOperation.new('ILIKE', column, Arel::Nodes.build_quoted(pattern))
    end

    deals.left_joins(:contact, :company).where(conditions.reduce { |node, condition| node.or(condition) })
  end

  def invalid_period?
    PERIOD_PARAMS.any? { |key| params[key].present? && period_bound(key).nil? }
  end

  def render_invalid_period_error
    render_could_not_create_error(I18n.t('errors.crm_pipeline.invalid_date_range'))
  end

  def period_from
    @period_from ||= period_bound(:from)&.beginning_of_day
  end

  def period_to
    @period_to ||= period_bound(:to)&.end_of_day
  end

  def period_bound(key)
    return nil if params[key].blank?

    Date.parse(params[key].to_s)
  rescue Date::Error
    nil
  end

  def summary_params
    params.permit(:pipeline_id, :currency, :from, :to, :timezone)
  end

  def closable_status?
    CrmPipeline::Deals::CloseService::CLOSE_STATUSES.include?(params[:status].to_s)
  end

  def fetch_deal
    @deal = Current.account.deals.visible_to(Current.account_user).find(params[:id])
  end

  def permitted_params
    params.require(:deal).permit(
      :name, :value, :currency, :probability, :expected_close_date, :loss_note, :position, :source,
      :pipeline_id, :pipeline_stage_id, :contact_id, :company_id, :assignee_id, :lost_reason_id,
      custom_attributes: {}
    )
  end
end
