# Sends a Salesbot step's message into the conversation the flow is driving. It mirrors how
# the flat action service posts a bot message (nil sender, non-private), so a flow message
# is attributed and delivered like any other bot reply. Interactive content (`input_select`
# with items) rides along in content_attributes, which is where the widget and the channel
# senders read it from.
class AutomationFlows::MessageSender
  pattr_initialize [:run!, :payload!]

  def perform
    return if conversation.blank?

    Messages::MessageBuilder.new(nil, conversation, message_params).perform
  end

  private

  def conversation
    run.conversation
  end

  # A text step sends only content; an interactive step adds its content_type and items so
  # the message renders as buttons/options where the channel supports it.
  def message_params
    params = {
      content: payload['content'].to_s,
      private: false,
      content_attributes: { automation_flow_id: run.automation_flow_id }
    }
    content_type = payload['content_type'].presence
    return params if content_type.blank? || content_type == 'text'

    params.merge(content_type: content_type, content_attributes: content_attributes)
  end

  def content_attributes
    attributes = { automation_flow_id: run.automation_flow_id }
    attributes[:items] = normalized_items if payload['content_type'] == 'input_select'
    attributes
  end

  def normalized_items
    Array(payload['items']).filter_map do |item|
      item = item.to_h.with_indifferent_access
      next if item['title'].blank?

      { title: item['title'], value: item['value'].presence || item['title'] }
    end
  end
end
