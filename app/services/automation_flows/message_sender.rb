# Sends a Salesbot step's message into the conversation the flow is driving. It mirrors how
# the flat action service posts a bot message (nil sender, non-private), so a flow message
# is attributed and delivered like any other bot reply. Interactive content (`input_select`
# with items) rides along in content_attributes, which is where the widget and the channel
# senders read it from.
#
# The text may carry Liquid tokens. The deal and the values captured earlier in the run are
# exposed as extra drops (`deal`, `var`), so a step can write `{{deal.name}}` or
# `{{var.orcamento}}`; the contact/agent/inbox/account drops the message model already
# provides work here too.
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
  # the message renders as buttons/options where the channel supports it. Only the website
  # widget opens a link button; on WhatsApp, Instagram and the other channels a reply button
  # cannot carry a URL, so the links go in the text and only the answer buttons stay.
  def message_params
    params = {
      content: content_with_links,
      private: false,
      content_attributes: { automation_flow_id: run.automation_flow_id },
      liquid_drops: extra_drops
    }
    return params unless interactive? && answer_items.any?

    params.merge(content_type: 'input_select', content_attributes: content_attributes)
  end

  def interactive?
    payload['content_type'] == 'input_select'
  end

  def links_as_buttons?
    conversation.inbox.web_widget?
  end

  def answer_items
    @answer_items ||= links_as_buttons? ? normalized_items : normalized_items.reject { |item| item[:uri].present? }
  end

  def link_items
    return [] if !interactive? || links_as_buttons?

    normalized_items.select { |item| item[:uri].present? }
  end

  def content_with_links
    lines = link_items.map { |item| "#{item[:title]}: #{item[:uri]}" }
    [payload['content'].to_s, *lines].join("\n")
  end

  # The drops the message model merges over its defaults: the deal this run is driving, the
  # run's captured variables, and two handy values a step can print. `var` reads a variable
  # by name, so `{{var.orcamento}}` resolves to whatever an earlier ask stored; `rand` is a
  # fresh random integer and `current_date` today's date, so a message can stay unique
  # without the author hardcoding it.
  def extra_drops
    drops = {}
    drops['deal'] = DealDrop.new(run.deal) if run.deal.present?
    drops['var'] = (run.variables || {})
    drops['rand'] = rand(1..1_000_000)
    drops['current_date'] = Time.zone.today.to_s
    drops
  end

  # Item titles are rendered here (the message model only renders the content), so they need
  # the full drop set: the standard contact/agent/conversation/inbox/account drops the model
  # uses, plus this run's extras.
  def item_drops
    {
      'contact' => ContactDrop.new(conversation.contact),
      'agent' => UserDrop.new(conversation.assignee),
      'conversation' => ConversationDrop.new(conversation),
      'inbox' => InboxDrop.new(conversation.inbox),
      'account' => AccountDrop.new(conversation.account)
    }.merge(extra_drops)
  end

  # Item titles are rendered here (the message model only renders the content), using the
  # same drops, so a button can read `{{contact.name}}` or a captured value too. An item may
  # carry an optional `uri` (a link button) that the widget opens instead of answering with.
  def normalized_items
    @normalized_items ||= Array(payload['items']).filter_map do |item|
      item = item.to_h.with_indifferent_access
      next if item['title'].blank?

      {
        title: render_liquid(item['title']),
        value: render_liquid(item['value']).presence || item['title']
      }.tap do |normalized|
        uri = render_liquid(item['uri'])
        normalized[:uri] = uri if uri.present?
      end
    end
  end

  def render_liquid(text)
    Liquid::Template.parse(text.to_s).render(item_drops)
  rescue Liquid::Error
    text.to_s
  end

  def content_attributes
    attributes = { automation_flow_id: run.automation_flow_id }
    attributes[:items] = answer_items if interactive?
    attributes
  end
end
