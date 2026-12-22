# The point where the AI agent and everyone else agree on who spoke first.
#
# Every message insert (customer, team member or agent) updates its
# conversation row before committing (Conversation#record_message_activity!),
# which row-locks the conversation until the commit. The agent takes that
# same row lock (SELECT ... FOR UPDATE) for its final check and its insert, in
# one short transaction:
#
# - a customer or team message committed before the lock is seen by the
#   check, and the agent drops its answer;
# - one still being written waits for the agent's commit and lands after it.
#
# Final checks acquire the account, agent and channel locks in that order
# after the conversation. The provider call runs outside this transaction.
#
# The row is re-read under the lock (reload with FOR UPDATE), so the checks
# see the conversation as it is now (status, handover) and not as it was when
# the job started. The agent never saves the conversation object itself, so
# anything changed on it in memory is discarded, never refused.
module AiAgents::ConversationLock
  module_function

  def with(conversation)
    Conversation.transaction do
      conversation.reload(lock: true)
      yield
    end
  end
end
