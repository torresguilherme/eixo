class Api::V1::Accounts::Deals::TasksController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CrmPipelineFeatureGate

  before_action :check_authorization
  before_action :fetch_deal
  before_action :fetch_task, only: [:update, :complete, :reopen]

  def index
    @tasks = @deal.tasks.ordered
  end

  def create
    @task = CrmPipeline::Tasks::CreateService.new(
      account: Current.account,
      deal: @deal,
      created_by: Current.user,
      title: params.dig(:task, :title),
      notes: params.dig(:task, :notes),
      assignee_id: params.dig(:task, :assignee_id),
      due_at: params.dig(:task, :due_at)
    ).perform
  end

  def update
    @task.update!(permitted_params)
  end

  def complete
    @task.update!(status: :done)
    render :show
  end

  def reopen
    @task.update!(status: :open)
    render :show
  end

  private

  def fetch_deal
    @deal = Current.account.deals.find(params[:deal_id])
  end

  def fetch_task
    @task = @deal.tasks.find(params[:id])
  end

  def permitted_params
    params.require(:task).permit(:title, :notes, :status, :due_at, :assignee_id)
  end
end
