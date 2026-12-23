# Hands a Salesbot action step to the rule action service that owns it. A flow started by a
# deal event acts on the deal (owner, stage, task, webhook); any other flow acts on the
# conversation, and still reaches its deal for the deal-only actions (move_deal_stage). An
# action neither subject can take is skipped.
class AutomationFlows::ActionExecutor
  pattr_initialize [:run!, :step!]

  def perform
    action = step.payload.with_indifferent_access
    rule = AutomationFlows::StepRule.new(run.automation_flow, action)
    service = service_for(rule, action[:action_name])
    return if service.nil?

    # The rule services mark their own changes as made by the rule; the flow claims them
    # instead, so the events they cause do not start flows or rules again.
    Current.executed_by = run.automation_flow
    service.perform
  ensure
    Current.reset
  end

  private

  def service_for(rule, action_name)
    return deal_service(rule) if deal_action?(action_name) && deal_flow?
    return conversation_service(rule) if conversation_action?(action_name) && run.conversation
    return deal_service(rule) if deal_action?(action_name) && run.deal

    nil
  end

  def deal_flow?
    run.deal.present? && AutomationFlow::DEAL_EVENTS.include?(run.automation_flow.event_name)
  end

  def deal_action?(action_name)
    AutomationRule::DEAL_ACTIONS.include?(action_name)
  end

  def conversation_action?(action_name)
    AutomationRule.new.actions_attributes.include?(action_name)
  end

  def deal_service(rule)
    AutomationRules::DealActionService.new(rule, run.deal)
  end

  def conversation_service(rule)
    AutomationRules::ActionService.new(rule, run.account, run.conversation)
  end
end
