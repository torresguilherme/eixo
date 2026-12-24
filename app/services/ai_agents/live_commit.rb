# The last check of AiAgents::ConversationResponder, with everything locked: the prices, the
# conditions and the documents behind the answer are still the ones in force.
module AiAgents::LiveCommit
  private

  def commit_with_live_knowledge(result, &)
    priced = false
    sent = AiAgents::Commerce::Freshness.new(@conversation.account, (@evidence.commercial(result) if result)).hold do
      priced = true
      AiAgents::ExecutionEvidence.with_live_knowledge(@conversation.account_id, @evidence&.origins, &)
    end
    return if sent

    @run.reload
    priced ? skip('knowledge_changed', result) : leave_changed_price(result)
  end

  # A price or a condition changed while the answer was written: it does not go, and neither does
  # silence. The team takes over with the new amounts.
  def leave_changed_price(result)
    reply = writer.reply(@agent.handoff_text(conversation_language: @conversation.language))
    writer.handoff_note(reason_text('prices_changed'), memory, profile: memory.profile)
    mark_handed_off
    @run.finish!('handed_off', reason: 'prices_changed', reply_message_id: reply.id, **run_numbers(result))
  end
end
