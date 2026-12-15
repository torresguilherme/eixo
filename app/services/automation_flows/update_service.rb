# Updates a Salesbot flow. When `steps` is present it replaces the whole ordered list
# (the builder always sends the full sequence), so removals and reorderings both land.
class AutomationFlows::UpdateService
  pattr_initialize [:automation_flow!, :params!]

  def perform
    automation_flow.transaction do
      automation_flow.assign_attributes(flow_attributes)
      automation_flow.ordered_steps = AutomationFlowStep.normalize_steps(params[:steps]) if params.key?(:steps)
      automation_flow.save!
    end
    automation_flow
  end

  private

  def flow_attributes
    params.slice(:name, :description, :event_name, :conditions, :active, :stop_on_agent_reply, :active_hours, :inbox_ids)
  end
end
