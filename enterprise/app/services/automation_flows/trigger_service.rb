# Starts Salesbot flows for a business or conversation event. For every active flow bound
# to the event that is inside its activation window, applies to the event's inbox, and whose
# conditions match the subject, it opens a run and drives it. Flows run in addition to the
# flat AutomationRules of the same event: they are a separate, ordered builder and never
# replace the existing rule engine.
class AutomationFlows::TriggerService
  pattr_initialize [:account!, :event_name!, :conversation, :deal]

  def perform
    account.automation_flows.active.where(event_name: event_name).find_each do |flow|
      next unless flow.within_active_hours?
      next unless flow.applies_to_inbox?(inbox_id)
      next unless matches?(flow)

      start(flow)
    end
  end

  private

  def start(flow)
    run = account.automation_flow_runs.create!(automation_flow: flow, conversation: conversation, deal: deal)
    AutomationFlows::RunService.new(run: run).perform
  end

  # The inbox the event happened on, used to honor a flow's channel binding. A conversation
  # carries it directly; a deal uses its first linked conversation. A subject with no
  # inbox leaves this nil, so only flows bound to no inbox fire.
  def inbox_id
    conversation&.inbox_id || deal&.conversations&.first&.inbox_id
  end

  # Conditions use the same shape the rule engine stores. Deal conditions evaluate in Ruby
  # (the conversation filter compiles to conversation SQL, which a deal has none of), so
  # the subject picks the matching evaluator. The flow stands in as the condition source.
  def matches?(flow)
    return true if flow.conditions.blank?
    return CrmPipeline::Deals::AutomationConditionService.new(rule: flow, deal: deal).perform if deal.present?

    AutomationRules::ConditionsFilterService.new(flow, conversation).perform
  end
end
