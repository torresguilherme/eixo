# Drives the conversational side of Salesbot flows. It reads the contact's answers to an
# `ask` step — the widget submits an answer by PATCHing the bot's question message with
# `submitted_values`, which dispatches MESSAGE_UPDATED (the same event the CSAT listener
# reads a survey response from); a plain-text question is answered with an ordinary incoming
# message (MESSAGE_CREATED). It also fires the `first_message_of_day` trigger on a contact's
# first incoming message of the day. Runs only for accounts with the CRM pipeline feature,
# like every other flow entry point.
class AutomationFlowListener < BaseListener
  def message_updated(event)
    message = extract_message_and_account(event)[0]
    return unless flow_account?(message)
    # Only a submitted answer closes an ask; edits with no submitted values are ignored.
    return if message.submitted_values.blank?
    return unless AutomationFlowRun.awaiting_reply.exists?(awaiting_message_id: message.id)

    AutomationFlows::AnswerService.new(answer: message, conversation: message.conversation).perform
  end

  def message_created(event)
    message = extract_message_and_account(event)[0]
    return unless flow_account?(message)
    return unless message.incoming?

    start_first_message_of_day(message)
    capture_answer(message)
  end

  private

  # The `first_message_of_day` trigger: a contact's first incoming of the day on a channel
  # starts any flow bound to that event. Runs on every incoming message; the service decides.
  def start_first_message_of_day(message)
    AutomationFlows::FirstMessageOfDayService.new(account: message.account, message: message).perform
  end

  # An incoming text reply can answer a parked `ask` step. Interactive answers arrive as a
  # message update instead, handled in #message_updated.
  def capture_answer(message)
    return if message.content_type != 'text' || message.content.blank?
    return unless AutomationFlowRun.awaiting_reply.exists?(conversation_id: message.conversation_id)

    AutomationFlows::AnswerService.new(answer: message, conversation: message.conversation).perform
  end

  def flow_account?(message)
    message.present? && message.account&.feature_enabled?('crm_pipeline')
  end
end
