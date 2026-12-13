class Api::V1::Accounts::PipelinesController < Api::V1::Accounts::BaseController
  include CrmPipelineFeatureGate
  include CrmPipelineErrorHandler

  before_action :check_authorization
  before_action :fetch_pipeline, only: [:show, :update, :destroy]

  def index
    @pipelines = Current.account.pipelines.ordered.includes(:pipeline_stages)
  end

  def show; end

  # Optional `stages` create the pipeline already set up (from a template), in
  # one transaction: either the pipeline and all its stages, or nothing.
  def create
    ActiveRecord::Base.transaction do
      @pipeline = Current.account.pipelines.create!(permitted_params)
      stage_params.each_with_index do |stage, index|
        @pipeline.pipeline_stages.create!(stage.merge(account: Current.account, position: index))
      end
    end
    @pipeline.reload
  end

  def update
    @pipeline.update!(permitted_params)
  end

  def destroy
    @pipeline.destroy!
    head :ok
  end

  private

  def permitted_params
    params.require(:pipeline).permit(:name, :description, :is_default, :position)
  end

  def stage_params
    Array(params.dig(:pipeline, :stages)).first(20).map do |stage|
      stage.permit(:name, :stage_type, :probability, :color).to_h.symbolize_keys
    end
  end

  def fetch_pipeline
    @pipeline = Current.account.pipelines.find(params[:id])
  end
end
