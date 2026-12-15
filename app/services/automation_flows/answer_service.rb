# Captures a contact's answer to an `ask` Salesbot step and resumes the flow. An interactive
# question is answered by updating the question message (the widget PATCHes the bot message
# with `submitted_values`), so this service is driven from the message_updated event,
# mirroring how CsatSurveys::ResponseBuilder reads a submitted CSAT survey. A plain-text
# question is answered with an ordinary incoming message, so the listener also calls this
# with the contact's reply. Either way the answer is written to the step's target (contact
# custom attribute, deal custom attribute, or a run variable) and the run resumes.
class AutomationFlows::AnswerService
  # How many times a failing validation makes the bot re-ask before it stops replying. The
  # await window then expires and the run moves on, so a contact stuck on a bad answer cannot
  # keep the run parked forever.
  MAX_ATTEMPTS = 3

  # `answer` is the message that carries the answer: the updated question for an interactive
  # question, or the incoming reply for a text question. `conversation` is the thread the run
  # is moving through.
  pattr_initialize [:answer!, :conversation]

  def perform
    run = pending_run
    return if run.blank?

    value = extract_value
    return if value.blank?
    return unless valid_answer?(run, value)
    return unless run.claim_answer!(run.awaiting_message_id)

    store_answer(run, value)
    AutomationFlows::RunService.new(run: run).perform
  end

  private

  # The run parked on the question this answer closes. An interactive answer names the
  # question message; a plain-text reply has no message id to point at, so it claims the run
  # awaiting a reply in this conversation.
  def pending_run
    return @pending_run if defined?(@pending_run)

    @pending_run = interactive? ? awaiting_in_conversation.find_by(awaiting_message_id: answer.id) : awaiting_in_conversation.first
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
    return option_value(answer.content.to_s) unless interactive?

    submitted = answer.submitted_values
    return submitted.to_s if submitted.is_a?(String)

    Array(submitted).filter_map { |entry| entry.to_h.with_indifferent_access['value'] }.first.to_s
  end

  # Off the website widget a button answer arrives as ordinary text: WhatsApp, Instagram and
  # the others send the tapped option's title (cut to the channel's length limit), and a
  # contact may also type the option's number or title. When the parked question offered
  # options, the reply is mapped back to the option's value, so a branch on that value
  # matches whatever channel the answer came from. Free text stays as typed.
  def option_value(text)
    items = Array(ask_payload(pending_run)&.dig('items')).map { |item| item.to_h.with_indifferent_access }
    return text if items.empty?

    reply = text.strip
    picked = option_by_number(items, reply) || option_by_text(items, reply)
    picked ? (picked[:value].presence || picked[:title]).to_s : text
  end

  def option_by_number(items, reply)
    return unless reply.match?(/\A\d{1,2}\z/)

    items[reply.to_i - 1] if reply.to_i.between?(1, items.size)
  end

  def option_by_text(items, reply)
    normalized = reply.downcase
    items.find do |item|
      title = item[:title].to_s.downcase
      value = item[:value].to_s.downcase
      [title, value].include?(normalized) || (normalized.length >= 3 && title.start_with?(normalized.delete_suffix('...')))
    end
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

  # Runs the ask step's optional validation. A failing answer is not stored and the run stays
  # parked so the contact can try again: when the ask carries an error message we send it, and
  # after MAX_ATTEMPTS we stop replying (the await window eventually expires and the run moves
  # on) so a persistent bad answer cannot loop forever. Returns true when the answer is usable.
  def valid_answer?(run, value)
    validation = ask_payload(run)&.dig('validation').to_h.with_indifferent_access
    return true if validation.blank? || validation[:type].blank? || validation[:type] == 'none'
    return true if validators_match(validation, value)

    reply_invalid(run, validation)
    false
  end

  def validators_match(validation, value)
    case validation[:type]
    when 'email' then value.match?(URI::MailTo::EMAIL_REGEXP)
    when 'phone' then value.match?(/\A\+?[0-9][0-9\s().-]{5,}\z/)
    when 'regex' then regex_match?(validation[:pattern], value)
    when 'range' then range_match?(validation, value)
    else true
    end
  end

  def regex_match?(pattern, value)
    return false if pattern.blank?

    Regexp.new(pattern).match?(value)
  rescue RegexpError => e
    ChatwootExceptionTracker.new(e, account: conversation.account).capture_exception
    false
  end

  def range_match?(validation, value)
    return false unless value.match?(/\A-?\d+(\.\d+)?\z/)

    number = value.to_f
    number.between?(validation[:min].to_f, validation[:max].to_f)
  end

  def reply_invalid(run, validation)
    attempts = run.variables.to_h['__validation_attempts'].to_i + 1
    run.update!(variables: (run.variables || {}).merge('__validation_attempts' => attempts))
    return if attempts > MAX_ATTEMPTS

    message = validation[:message].presence || I18n.t('errors.crm_pipeline.automation_flows.answer_invalid')
    Messages::MessageBuilder.new(
      nil, conversation,
      { content: message, private: false, content_attributes: { automation_flow_id: run.automation_flow_id },
        liquid_drops: validation_drops(run) }
    ).perform
  end

  # The same extra drops a normal step message gets, so the error text may read the deal or a
  # captured value too.
  def validation_drops(run)
    drops = { 'var' => run.variables || {} }
    drops['deal'] = DealDrop.new(run.deal) if run.deal.present?
    drops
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
