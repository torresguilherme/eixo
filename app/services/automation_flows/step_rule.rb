# Presents one flow step as the single-action "rule" the rule action services run, so an
# action step behaves exactly like the same action in a flat automation rule. The flow
# stands in for the rule's event name (webhook payloads) and account; a flow has no rule id
# and no stored files.
class AutomationFlows::StepRule
  attr_reader :actions

  delegate :account, :event_name, to: :@flow

  def initialize(flow, action)
    @flow = flow
    @actions = [action]
  end

  def id
    nil
  end
end
