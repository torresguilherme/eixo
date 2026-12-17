# Answers a customer's message with the inbox's AI agent, when the agent is on
# duty and the conversation is still the agent's to handle:
#
# - no person from the team has replied (being assigned is not enough: inboxes
#   assign new conversations automatically, before anyone has read them);
# - the agent hasn't handed it over yet;
# - the message is still the customer's latest (several quick messages get one
#   answer, from the job of the last one).
#
# When the model asks to hand over, the customer gets the handover text, the
# team gets a private note with the reason and the conversation stays open for
# a person. Errors (no key, OpenAI down) also hand over, so no customer is left
# without an answer.
class AiAgents::ConversationResponder
  def initialize(message)
    @message = message
    @conversation = message.conversation
    @agent = @conversation.inbox.ai_agent
  end

  def perform
    return unless should_answer?

    result = AiAgents::ReplyService.new(agent: @agent, history: history).perform
    # The model takes seconds: a person may have answered, or the customer
    # written again (that message's own job answers), in the meantime.
    return unless still_ours?

    if result[:handoff] || result[:reply].blank?
      hand_over(result[:reply], result[:handoff_reason])
    else
      send_reply(result[:reply])
    end
  rescue AiAgents::ReplyService::MissingApiKeyError
    hand_over(nil, I18n.t('ai_agents.errors.missing_api_key', locale: locale))
  rescue AiAgents::ReplyService::ReplyError => e
    Rails.logger.warn("[AiAgent #{@agent&.id}] reply failed: #{e.message}")
    hand_over(nil, I18n.t('ai_agents.errors.reply_failed', locale: locale))
  end

  def should_answer?
    customer_message? && @agent&.on_duty? && agent_owns_conversation? && latest_customer_message?
  end

  private

  def customer_message?
    @message.incoming? && !@message.private?
  end

  # Open, not handed over yet, and no person from the team has answered it.
  def agent_owns_conversation?
    (@conversation.open? || @conversation.pending?) && !handed_off? && !team_replied?
  end

  def handed_off?
    ActiveModel::Type::Boolean.new.cast((@conversation.additional_attributes || {})[AiAgent::HANDOFF_ATTRIBUTE])
  end

  def team_replied?
    @conversation.messages.outgoing.exists?(private: false, sender_type: 'User')
  end

  def latest_customer_message?
    @conversation.messages.incoming.maximum(:id) == @message.id
  end

  def still_ours?
    @conversation.reload
    agent_owns_conversation? && latest_customer_message?
  end

  # The latest messages, oldest first. `reorder` matters: Message has a
  # default `order(created_at: :asc)`, and a plain `order` would only add a
  # tie-breaker to it, picking the conversation's FIRST messages instead.
  def history
    @conversation.messages
                 .where(private: false, message_type: %i[incoming outgoing])
                 .reorder(created_at: :desc, id: :desc).limit(AiAgents::ReplyService::HISTORY_LIMIT)
                 .to_a.reverse
                 .filter_map { |message| history_entry(message) }
  end

  def history_entry(message)
    text = message.content.presence || attachment_text(message)
    return if text.blank?

    { role: message.incoming? ? 'user' : 'assistant', content: text }
  end

  def attachment_text(message)
    return if message.attachments.empty?

    I18n.t('ai_agents.attachment', type: message.attachments.first.file_type, locale: locale)
  end

  def send_reply(text)
    create_message(content: text)
  end

  def hand_over(text, reason)
    create_message(content: text.presence || @agent.handoff_text)
    create_message(content: I18n.t('ai_agents.handoff_note', name: @agent.name,
                                                             reason: reason.presence || '-', locale: locale),
                   private: true)
    attributes = (@conversation.additional_attributes || {}).merge(AiAgent::HANDOFF_ATTRIBUTE => true)
    @conversation.update!(additional_attributes: attributes, status: :open)
  end

  def create_message(content:, private: false)
    @conversation.messages.create!(
      account_id: @conversation.account_id,
      inbox_id: @conversation.inbox_id,
      message_type: :outgoing,
      private: private,
      content: content,
      content_attributes: { ai_agent_id: @agent.id }
    )
  end

  def locale
    @conversation.account.locale.presence || I18n.default_locale
  end
end
