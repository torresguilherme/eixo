class Api::V1::Accounts::PipelinesController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CrmPipelineFeatureGate
  include Concerns::CrmPipelineErrorHandler

  before_action :check_authorization
  before_action :fetch_pipeline, only: [:show, :update, :destroy]

  def index
    @pipelines = Current.account.pipelines.ordered.includes(:pipeline_stages)
  end

  def show; end

  def create
    @pipeline = Current.account.pipelines.create!(permitted_params)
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

  def fetch_pipeline
    @pipeline = Current.account.pipelines.find(params[:id])
  end
end
