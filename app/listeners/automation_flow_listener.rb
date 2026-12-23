# Starts and drives Salesbot flows from account events.
#
# - Conversation events (created, opened, updated, resolved) and an incoming message start
#   the flows bound to that event, with the conversation (and its open deal) as subject.
# - Deal events (created, stage changed, won, lost) start the deal flows, with the deal (and
#   its latest conversation) as subject.
# - The contact's first incoming message of the day fires `first_message_of_day`.
# - An answer to an `ask` step resumes the run parked on it: an interactive answer arrives
#   as an update to the question message (`submitted_values`), a text answer as an ordinary
#   incoming message.
#
# Changes made by a flow or a rule never start flows again, so a flow that moves a deal
# cannot loop on deal_stage_changed. Runs only for accounts with the CRM pipeline on.
class AutomationFlowListener < BaseListener
  CONVERSATION_EVENTS = %w[conversation_created conversation_opened conversation_updated conversation_resolved].freeze
  DEAL_EVENTS = %w[deal_created deal_stage_changed deal_won deal_lost].freeze

  CONVERSATION_EVENTS.each do |event_name|
    define_method(event_name) do |event|
      start_conversation_flows(event, event_name)
    end
  end

  DEAL_EVENTS.each do |event_name|
    define_method(event_name) do |event|
      start_deal_flows(event, event_name)
    end
  end

  def message_updated(event)
    message = extract_message_and_account(event)[0]
    return unless flow_account?(message)

    # A flow message the channel could not deliver stops the run: continuing would send the
    # steps after it as if the customer had received the message.
    return skip_failed_delivery(message) if message_failed?(message)

    # Only a submitted answer closes an ask; edits with no submitted values are ignored.
    return if message.submitted_values.blank?
    return unless AutomationFlowRun.awaiting_reply.exists?(awaiting_message_id: message.id)

    AutomationFlows::AnswerService.new(answer: message, conversation: message.conversation).perform
  end

  def message_created(event)
    message = extract_message_and_account(event)[0]
    return unless flow_account?(message)
    return stop_runs_for_agent_reply(message) if agent_reply?(message)
    return unless message.incoming?
    return if message.activity? || message.private?

    # A reply to a parked question is that question's answer, not a new conversation turn.
    return if capture_answer(message)

    AutomationFlows::FirstMessageOfDayService.new(account: message.account, message: message).perform
    trigger(message.account, 'message_created', conversation: message.conversation)
  end

  private

  def start_conversation_flows(event, event_name)
    return if performed_by_automation?(event)

    conversation = event.data[:conversation]
    return unless flow_account?(conversation)

    trigger(conversation.account, event_name, conversation: conversation)
  end

  def start_deal_flows(event, event_name)
    return if performed_by_automation?(event)

    deal = event.data[:deal]
    return unless flow_account?(deal)

    trigger(deal.account, event_name, deal: deal, stage_snapshot: deal_snapshot(event.data[:deal_stage_change]))
  end

  # The stage the deal entered with this event. Flows start from a background job, so the
  # deal may already sit in a later stage; a stage filter must see the one it entered.
  def deal_snapshot(stage_change)
    return if stage_change&.to_stage_id.blank?

    { 'pipeline_stage_id' => stage_change.to_stage_id }
  end

  def trigger(account, event_name, conversation: nil, deal: nil, stage_snapshot: nil)
    return unless account.automation_flows.active.exists?(event_name: event_name)

    AutomationFlows::TriggerService.new(account: account, event_name: event_name, conversation: conversation, deal: deal,
                                        stage_snapshot: stage_snapshot).perform
  end

  # An incoming text reply can answer a parked `ask` step. Returns true when it did.
  def capture_answer(message)
    return false if message.content_type != 'text' || message.content.blank?
    return false unless AutomationFlowRun.awaiting_reply.exists?(conversation_id: message.conversation_id)

    AutomationFlows::AnswerService.new(answer: message, conversation: message.conversation).perform
    true
  end

  def flow_account?(record)
    record.present? && record.account&.feature_enabled?('crm_pipeline')
  end

  def performed_by_automation?(event)
    performer = event.data[:performed_by]
    performer.instance_of?(AutomationFlow) || performer.instance_of?(AutomationRule)
  end

  # A message an agent wrote to the customer, by hand. Bot and automation messages have no
  # user sender, and private notes do not reach the customer.
  def agent_reply?(message)
    message.outgoing? && !message.private? && message.sender_type == 'User'
  end

  # Once an agent takes over, the flows that stop on an agent reply let go of the
  # conversation: their running or parked runs there are skipped.
  def stop_runs_for_agent_reply(message)
    AutomationFlowRun.where(conversation_id: message.conversation_id, status: %w[running waiting])
                     .joins(:automation_flow).where(automation_flows: { stop_on_agent_reply: true })
                     .find_each { |run| run.update!(status: :skipped, skip_reason: 'agent_replied') }
  end

  # A flow message that the channel marked failed.
  def message_failed?(message)
    message.outgoing? && message.failed? && message.content_attributes['automation_flow_id'].present?
  end

  # Stops the run parked on this message so it does not walk the steps after a message the
  # customer never received.
  def skip_failed_delivery(message)
    run = AutomationFlowRun.awaiting_reply.find_by(awaiting_message_id: message.id)
    run&.update!(status: :skipped, skip_reason: 'delivery_failed')
  end
end
