# Only public customer and agent dialogue enters the context, within the
# privacy cutoff and the existing bounded history window. `previous` is the closed
# conversation this one continues, when the channel opens a new one at each return.
class AiAgents::ConversationHistory
  FETCH_LIMIT = 40

  def initialize(conversation, cutoff:, previous: nil)
    @conversation = conversation
    @conversation_ids = [conversation.id, previous&.id].compact
    @cutoff = cutoff
  end

  def entries
    messages = Message.where(account_id: @conversation.account_id, conversation_id: @conversation_ids, private: false,
                             message_type: %i[incoming outgoing])
    messages = messages.where(created_at: @cutoff..) if @cutoff
    messages.reorder(created_at: :desc, id: :desc).limit(FETCH_LIMIT)
            .includes(:attachments).to_a.reverse.filter_map { |message| history_entry(message) }
  end

  private

  def history_entry(message)
    text = message.content.presence || attachment_text(message)
    return if text.blank?

    { role: message.incoming? ? 'user' : 'assistant', content: text, at: message.created_at }
  end

  def attachment_text(message)
    return if message.attachments.empty?

    locale = @conversation.account.locale.presence || I18n.default_locale
    I18n.t('ai_agents.attachment', type: message.attachments.first.file_type, locale: locale)
  end
end
