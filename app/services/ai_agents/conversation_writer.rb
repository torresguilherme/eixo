# Writes the agent's messages into a conversation: the reply the customer reads, through
# the emoji setting, and the private notes that keep the team informed.
class AiAgents::ConversationWriter
  def initialize(conversation, agent)
    @conversation = conversation
    @agent = agent
  end

  def reply(text)
    create(content: AiAgents::EmojiFilter.apply(text, @agent.emoji_mode))
  end

  # known: what holds the facts and the state, the turn's result or the saved memory.
  def handoff_note(reason, known, profile:)
    note(AiAgents::HandoffNote.new(agent: @agent, reason: reason, facts: known.facts, state: known.state, profile: profile).text)
  end

  # The reply left something for the team to confirm: they have to know (AiAgents::TeamPromise).
  def pending_note(result, message)
    question = result.state.intent.presence || message.content.to_s.truncate(200)
    note(I18n.t('ai_agents.pending_note', name: @agent.name, question: question, locale: locale))
  end

  def delayed_note
    note(I18n.t('ai_agents.delayed_note', name: @agent.name, locale: locale))
  end

  private

  def note(text)
    create(content: text, private: true)
  end

  def create(content:, private: false)
    @conversation.messages.create!(
      account: @conversation.account, inbox: @conversation.inbox, message_type: :outgoing,
      private: private, content: content, content_attributes: { ai_agent_id: @agent.id }
    )
  end

  def locale
    @conversation.account.locale.presence || I18n.default_locale
  end
end
