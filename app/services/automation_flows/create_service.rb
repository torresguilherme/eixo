# Creates a Salesbot flow with its ordered steps in one write. Step order comes from the
# array the builder sends, so the client never has to number positions correctly.
class AutomationFlows::CreateService
  pattr_initialize [:account!, :params!]

  def perform
    account.automation_flows.create! do |flow|
      flow.assign_attributes(flow_attributes)
      flow.ordered_steps = step_attributes
    end
  end

  private

  def flow_attributes
    params.slice(:name, :description, :event_name, :conditions, :active, :stop_on_agent_reply, :active_hours, :inbox_ids)
  end

  def step_attributes
    AutomationFlowStep.normalize_steps(params[:steps])
  end
end
