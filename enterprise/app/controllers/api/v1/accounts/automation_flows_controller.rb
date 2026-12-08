# Salesbot flows: the visual, ordered automation builder for the CRM space. They live
# alongside (never replace) the flat automation rules, so this is a separate resource.
class Api::V1::Accounts::AutomationFlowsController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CrmPipelineFeatureGate

  before_action :check_authorization
  before_action :fetch_automation_flow, only: [:show, :update, :destroy, :simulate]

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

  # Dry-runs the flow against an optional deal and returns the path it would take, without
  # persisting a run or performing any action. Used by the builder's "test" panel.
  def simulate
    result = AutomationFlows::SimulationService.new(automation_flow: @automation_flow, deal: simulation_deal).perform
    render json: result
  end

  private

  def fetch_automation_flow
    @automation_flow = Current.account.automation_flows.find(params[:id])
  end

  # The deal the simulation is scored against, looked up within the account so a flow can
  # never be tested against another tenant's deal.
  def simulation_deal
    return if params[:deal_id].blank?

    Current.account.deals.find_by(id: params[:deal_id])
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
