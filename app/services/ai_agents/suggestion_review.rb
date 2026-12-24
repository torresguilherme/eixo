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
    return invalidate unless context.current?(@suggestion, memory: memory)

    review_content(context, content || @suggestion.content) || invalidate
  end

  def review_content(context, content)
    edited = content != @suggestion.content
    agent = context.agent if edited
    turn = AiAgents::LiveTurn.new(agent, @conversation) if edited
    origins = retrieved_origins
    origins += turn.context.sources.values.filter_map(&:origin) if edited
    with_what_it_was_made_of(origins) do
      reply = edited ? checked_edit(turn, agent, content) : content
      next :unprocessable_content if reply.blank?

      send_reply(reply, edited: edited)
    end
  end

  # nil when a price, a condition or a document is no longer the one the suggestion used.
  def with_what_it_was_made_of(origins, &)
    AiAgents::Commerce::Freshness.new(@conversation.account, @suggestion.ai_agent_run.evidence).hold do
      AiAgents::ExecutionEvidence.with_live_knowledge(@conversation.account_id, origins, &)
    end
  end

  def send_reply(content, edited:)
    message = Messages::MessageBuilder.new(@reviewer, @conversation, {
                                             content: content,
                                             content_attributes: { ai_reply_suggestion_id: @suggestion.id, ai_reply_edited: edited }
                                           }).perform
    @suggestion.ai_agent_run.update!(reply_message_id: message.id)
    @suggestion.close!('sent', reviewer: @reviewer)
    :ok
  end

  def checked_edit(turn, agent, content)
    calculated = Array(@suggestion.ai_agent_run.evidence['calculations']).pluck('text')
    verdict = turn.review(content, calculated: calculated)
    AiAgents::EmojiFilter.apply(content, agent.emoji_mode) if verdict.ok?
  end

  def retrieved_origins
    sources = @suggestion.ai_agent_run.evidence['retrieved_sources']
    Array(sources).filter_map { |source| source['origin']&.symbolize_keys }
  end

  def invalidate
    @suggestion.reload.close!('stale')
    :conflict
  end
end
