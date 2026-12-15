# Payload rules for the conversational steps (`message` and `ask`). A message sends
# content the contact reads; an ask sends the same content, then parks the run and stores
# the answer. Both share the content-shape checks, and an ask adds where the answer goes.
# Kept apart from the step model so the model stays focused on the step vocabulary.
module AutomationFlowStep::ConversationalContent
  # A message sends content the contact reads: a text body, or an interactive prompt with
  # items.
  def validate_message_payload
    validate_content(AutomationFlowStep::MESSAGE_CONTENT_TYPES)
  end

  # An ask sends the same content a message does, then waits for the answer and stores it.
  # It also needs a target describing where the captured value goes.
  def validate_ask_payload
    validate_content(AutomationFlowStep::ASK_CONTENT_TYPES)
    validate_ask_target
  end

  private

  def validate_content(allowed)
    errors.add(:payload, 'content is required') if payload['content'].to_s.strip.blank?
    validate_content_type(allowed)
    validate_interactive_items
  end

  def validate_content_type(allowed)
    content_type = payload['content_type'].presence || 'text'
    errors.add(:payload, "content_type #{content_type} is not supported") unless allowed.include?(content_type)
  end

  # An interactive prompt is useless without options, so reject one with no items. An item
  # may carry a link (`uri`) instead of an answer value; when it does, the uri must be an
  # http(s) address so the widget can open it safely.
  def validate_interactive_items
    return unless payload['content_type'] == 'input_select'

    items = Array(payload['items']).select { |item| item.respond_to?(:to_h) && item.to_h['title'].present? }
    return errors.add(:payload, 'interactive content requires at least one item') if items.empty?

    validate_item_links(items)
  end

  def validate_item_links(items)
    invalid = items.find do |item|
      uri = item.to_h['uri'].to_s
      uri.present? && uri !~ %r{\Ahttps?://}
    end
    errors.add(:payload, 'button link must be an http(s) url') if invalid
  end

  def validate_ask_target
    target = payload['target'].to_h
    scope = target['scope']
    return errors.add(:payload, 'ask requires a target scope') if scope.blank?
    return errors.add(:payload, "ask target scope #{scope} is not supported") unless AutomationFlowStep::ASK_TARGETS.include?(scope)

    validate_ask_target_field(target, scope)
  end

  # A variable target needs a name to store under; a contact/deal target needs the custom
  # attribute key to write to.
  def validate_ask_target_field(target, scope)
    if scope == 'variable'
      errors.add(:payload, 'ask variable requires a name') if target['name'].blank?
    elsif target['key'].blank?
      errors.add(:payload, 'ask target requires a key')
    end
  end
end
