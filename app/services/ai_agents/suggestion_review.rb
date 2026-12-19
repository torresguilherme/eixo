class AiAgents::SuggestionReview
  def initialize(suggestion, reviewer)
    @suggestion = suggestion
    @reviewer = reviewer
    @conversation = suggestion.conversation
  end

  def approve(content: nil)
    AiAgents::ConversationLock.with(@conversation) do
      @suggestion.reload
      next :conflict unless @suggestion.status == 'ready'

      context = AiAgents::SuggestionContext.new(@conversation, lock: true)
      next invalidate unless context.eligible?

      AiContactMemory.lock_for(@conversation.contact) { |memory| commit(context, memory, content) }
    end
  end

  def discard
    AiAgents::ConversationLock.with(@conversation) do
      @suggestion.reload
      next :conflict unless @suggestion.status.in?(%w[ready blocked])

      @suggestion.close!('discarded', reviewer: @reviewer)
      :ok
    end
  end

  private

  def commit(context, memory, content)
    next_content = content || @suggestion.content
    edited = next_content != @suggestion.content
    return invalidate unless context.current?(@suggestion, memory: memory) && sources_live?

    next_content = checked_edit(context.agent, next_content) if edited
    return :unprocessable_content if next_content.blank?

    message = Messages::MessageBuilder.new(@reviewer, @conversation, {
                                             content: next_content,
                                             content_attributes: { ai_reply_suggestion_id: @suggestion.id, ai_reply_edited: edited }
                                           }).perform
    @suggestion.ai_agent_run.update!(reply_message_id: message.id)
    @suggestion.close!('sent', reviewer: @reviewer)
    :ok
  end

  def checked_edit(agent, content)
    verdict = AiAgents::LiveTurn.new(agent, @conversation).review(content)
    AiAgents::EmojiFilter.apply(verdict.reply, agent.emoji_mode) if verdict.ok?
  end

  def sources_live?
    sources = @suggestion.ai_agent_run.evidence['retrieved_sources']
    origins = Array(sources).filter_map { |source| source['origin']&.symbolize_keys }
    AiAgents::ExecutionEvidence.knowledge_live?(@conversation.account_id, origins)
  end

  def invalidate
    @suggestion.close!('stale')
    :conflict
  end
end
