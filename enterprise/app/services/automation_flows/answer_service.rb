# Captures a contact's answer to an `ask` Salesbot step and resumes the flow. An interactive
# question is answered by updating the question message (the widget PATCHes the bot message
# with `submitted_values`), so this service is driven from the message_updated event,
# mirroring how CsatSurveys::ResponseBuilder reads a submitted CSAT survey. A plain-text
# question is answered with an ordinary incoming message, so the listener also calls this
# with the contact's reply. Either way the answer is written to the step's target (contact
# custom attribute, deal custom attribute, or a run variable) and the run resumes.
class AutomationFlows::AnswerService
  # `answer` is the message that carries the answer: the updated question for an interactive
  # question, or the incoming reply for a text question. `conversation` is the thread the run
  # is moving through.
  pattr_initialize [:answer!, :conversation]

  def perform
    run = pending_run
    return if run.blank?

    value = extract_value
    return if value.blank?
    return unless run.claim_answer!(run.awaiting_message_id)

    store_answer(run, value)
    AutomationFlows::RunService.new(run: run).perform
  end

  private

  # The run parked on the question this answer closes. An interactive answer names the
  # question message; a plain-text reply has no message id to point at, so it claims the run
  # awaiting a reply in this conversation.
  def pending_run
    return awaiting_in_conversation.find_by(awaiting_message_id: answer.id) if interactive?

    awaiting_in_conversation.first
  end

  def interactive?
    answer.submitted_values.present?
  end

  def awaiting_in_conversation
    @awaiting_in_conversation ||= AutomationFlowRun.awaiting_reply.where(conversation_id: conversation.id)
  end

  # The answer value: the first submitted value's value for an interactive question, or the
  # plain text of the reply. Channel senders normalize submitted values to `[{ name, value }]`
  # and older bot flows used `[{ title, value }]`; both carry `value`.
  def extract_value
    return answer.content.to_s unless interactive?

    submitted = answer.submitted_values
    return submitted.to_s if submitted.is_a?(String)

    Array(submitted).filter_map { |entry| entry.to_h.with_indifferent_access['value'] }.first.to_s
  end

  # The payload of the ask step the run is parked on. The run already advanced its
  # next_position past the ask, so the ask is the step before it.
  def ask_payload(run)
    step = run.automation_flow.steps.find_by(position: run.next_position - 1)
    step&.payload&.with_indifferent_access
  end

  def store_answer(run, value)
    target = ask_payload(run)&.dig('target').to_h.with_indifferent_access
    case target[:scope]
    when 'contact'
      write_custom_attribute(conversation.contact, target[:key], value)
    when 'deal'
      write_custom_attribute(run.deal, target[:key], value)
    else
      write_variable(run, target[:name] || target[:key], value)
    end
  end

  def write_custom_attribute(record, key, value)
    return if record.blank? || key.blank?

    record.update!(custom_attributes: (record.custom_attributes || {}).merge(key.to_s => value))
  rescue ActiveRecord::RecordInvalid => e
    ChatwootExceptionTracker.new(e, account: conversation.account).capture_exception
  end

  def write_variable(run, name, value)
    return if name.blank?

    run.update!(variables: (run.variables || {}).merge(name.to_s => value))
  end
end
