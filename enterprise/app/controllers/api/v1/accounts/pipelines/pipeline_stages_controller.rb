class Api::V1::Accounts::Pipelines::PipelineStagesController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CrmPipelineFeatureGate
  include Concerns::CrmPipelineErrorHandler

  before_action :check_authorization
  before_action :fetch_pipeline
  before_action :fetch_stage, only: [:update, :destroy]

  def index
    @pipeline_stages = @pipeline.pipeline_stages.ordered
  end

  def create
    @pipeline_stage = @pipeline.pipeline_stages.create!(permitted_params.merge(account: Current.account))
  end

  def update
    @pipeline_stage.update!(permitted_params)
  end

  def destroy
    @pipeline_stage.destroy!
    head :ok
  end

  private

  def fetch_pipeline
    @pipeline = Current.account.pipelines.find(params[:pipeline_id])
  end

  def fetch_stage
    @pipeline_stage = @pipeline.pipeline_stages.find(params[:id])
  end

  def permitted_params
    params.require(:pipeline_stage).permit(:name, :position, :stage_type, :probability, :color)
  end
end
