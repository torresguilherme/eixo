# Salesbot flows: the visual, ordered automation builder for the CRM space. They live
# alongside (never replace) the flat automation rules, so this is a separate resource.
class Api::V1::Accounts::AutomationFlowsController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CrmPipelineFeatureGate

  before_action :check_authorization
  before_action :fetch_automation_flow, only: [:show, :update, :destroy]

  def index
    @automation_flows = Current.account.automation_flows.order(:id)
  end

  def show; end

  def create
    @automation_flow = AutomationFlows::CreateService.new(account: Current.account, params: permitted_params).perform
    render :show
  end

  def update
    @automation_flow = AutomationFlows::UpdateService.new(automation_flow: @automation_flow, params: permitted_params).perform
    render :show
  end

  def destroy
    @automation_flow.destroy!
    head :ok
  end

  private

  def fetch_automation_flow
    @automation_flow = Current.account.automation_flows.find(params[:id])
  end

  # Steps carry nested payloads, so they are permitted with their own param shape
  # instead of a plain scalar list. The activation window is a nested hash too.
  def permitted_params
    params.require(:automation_flow).permit(
      :name, :description, :event_name, :active,
      conditions: [:attribute_key, :filter_operator, :query_operator, :custom_attribute_type, { values: [] }],
      active_hours: [:enabled, :start, :end, { days: [] }],
      inbox_ids: [],
      steps: [:kind, :position_x, :position_y, { payload: {} }]
    )
  end
end
