# Starts Salesbot flows for a business or conversation event. For every active flow bound
# to the event that is inside its activation window, applies to the event's inbox, and whose
# conditions match the subject, it opens a run and drives it. Flows run in addition to the
# flat AutomationRules of the same event: they are a separate, ordered builder and never
# replace the existing rule engine.
class AutomationFlows::TriggerService
  PROPOSAL_RESPONSE_WINDOW = 1.day
  CUSTOMER_MESSAGE_EVENTS = %w[message_created first_message_of_day].freeze

  # stage_snapshot: the stage a deal entered with a stage change, for the stage filter.
  pattr_initialize [:account!, :event_name!, :conversation, :deal, :proposal, :stage_snapshot]

  def perform
    account.automation_flows.active.where(event_name: event_name).find_each do |flow|
      next unless flow.within_active_hours?
      next unless flow.applies_to_inbox?(inbox_id)
      next unless matches?(flow)
      next if already_running?(flow)
      next if person_attending?(flow)

      start(flow)
    end
  end

  private

  # A flow that stops when a person replies does not start over them either: a customer
  # message in a conversation the team is answering is for the team. Counted since the
  # conversation was last opened, so a return after a closing starts flows again.
  def person_attending?(flow)
    return false unless flow.stop_on_agent_reply? && event_name.in?(CUSTOMER_MESSAGE_EVENTS) && run_conversation

    run_conversation.messages.team_replies.exists?(created_at: (run_conversation.status_changed_at || run_conversation.created_at)..)
  end

  # Like a sales bot, a flow does not start a second time for the same customer while an
  # earlier run of it is still walking or parked on a wait or question.
  def already_running?(flow)
    return false if proposal.present?

    scope = flow.runs.where(status: %w[running waiting])
    return scope.exists?(deal_id: run_deal.id) if deal.present?
    return scope.exists?(conversation_id: run_conversation.id) if run_conversation.present?

    false
  end

  def start(flow)
    return schedule_proposal_run(flow) if proposal.present?

    run = account.automation_flow_runs.create!(automation_flow: flow, conversation: run_conversation, deal: run_deal)
    AutomationFlows::RunService.new(run: run).perform
  end

  def schedule_proposal_run(flow)
    run = account.automation_flow_runs.create!(
      automation_flow: flow, conversation: run_conversation, deal: run_deal,
      status: :waiting, resume_at: proposal.sent_at + PROPOSAL_RESPONSE_WINDOW,
      variables: { _proposal_followup: { id: proposal.id, sent_at: proposal.sent_at.iso8601(6) } }
    )
    AutomationFlows::ResumeJob.set(wait_until: run.resume_at).perform_later(run)
  end

  # A deal flow talks to the customer in the deal's latest conversation (or the contact's),
  # the same one a deal rule's send_message uses, so message and ask steps work there too.
  def run_conversation
    @run_conversation ||= conversation || latest_deal_conversation
  end

  # A conversation flow reaches the open deal linked to the conversation, so an if step can
  # branch on the deal and move_deal_stage can move it.
  def run_deal
    @run_deal ||= deal || conversation&.deals&.open&.order(updated_at: :desc)&.first
  end

  def latest_deal_conversation
    return if deal.nil?

    deal.conversations.order(last_activity_at: :desc).first ||
      deal.contact&.conversations&.order(last_activity_at: :desc)&.first
  end

  # The inbox the event happened on, used to honor a flow's channel binding. A conversation
  # carries it directly; a deal uses its first linked conversation. A subject with no
  # inbox leaves this nil, so only flows bound to no inbox fire.
  def inbox_id
    run_conversation&.inbox_id
  end

  # Conditions use the same shape the rule engine stores. Deal conditions evaluate in Ruby
  # (the conversation filter compiles to conversation SQL, which a deal has none of), so
  # the subject picks the matching evaluator. The flow stands in as the condition source.
  def matches?(flow)
    return true if flow.conditions.blank?
    return AutomationRules::DealConditionsService.new(flow, deal, snapshot: stage_snapshot).perform if deal.present?

    AutomationRules::ConditionsFilterService.new(flow, conversation).perform
  end
end
