class Api::V1::Accounts::Pipelines::BoardsController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CrmPipelineFeatureGate
  include Concerns::CrmPipelineErrorHandler

  RESULTS_PER_PAGE = 25
  FILTERABLE_PARAMS = %i[status assignee_id contact_id].freeze
  DEAL_INCLUDES = %i[pipeline pipeline_stage contact company assignee lost_reason].freeze

  before_action :authorize_board
  before_action :fetch_pipeline
  before_action :fetch_requested_stage

  def show
    @columns = build_columns
  end

  private

  # The board exposes Deals, so it reuses the Deal index policy.
  def authorize_board
    check_authorization(Deal)
  end

  def fetch_pipeline
    @pipeline = Current.account.pipelines.find(params[:pipeline_id])
  end

  # A column load-more request names one stage; it must live in the requested
  # pipeline, otherwise the deal scope below would leak another pipeline's deals.
  def fetch_requested_stage
    return if params[:pipeline_stage_id].blank?

    @requested_stage = @pipeline.pipeline_stages.find(params[:pipeline_stage_id])
  end

  def build_columns
    counts = filtered_deals.where(pipeline_stage_id: board_stages.map(&:id)).group(:pipeline_stage_id).count

    board_stages.map do |stage|
      count = counts.fetch(stage.id, 0)
      {
        stage: stage,
        deals: stage_deals(stage),
        count: count,
        page: requested_page,
        has_more: requested_page * RESULTS_PER_PAGE < count
      }
    end
  end

  # Without an explicit stage the board opens with the first page of every stage.
  def board_stages
    return [@requested_stage] if @requested_stage

    @pipeline.pipeline_stages.ordered
  end

  def stage_deals(stage)
    filtered_deals
      .where(pipeline_stage_id: stage.id)
      .ordered
      .includes(*DEAL_INCLUDES)
      .page(requested_page)
      .per(RESULTS_PER_PAGE)
  end

  # Optional filters are applied in the database before pagination, so each
  # column's count and page reflect the same filtered scope.
  def filtered_deals
    @filtered_deals ||= FILTERABLE_PARAMS.reduce(@pipeline.deals) do |scope, key|
      params[key].present? ? scope.where(key => params[key]) : scope
    end
  end

  # A multi-stage board always starts at page one; only a single-column
  # load-more request may advance the page.
  def requested_page
    return 1 if @requested_stage.nil?

    [params[:page].to_i, 1].max
  end
end
