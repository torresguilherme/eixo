# Answers a customer's message with the AI agent a few seconds after it
# arrives: customers often send several short messages in a row, and only the
# job of the last one answers (see AiAgents::ConversationResponder).
#
# The job id is the claim token of the AiAgentRun, so a retry of this same job
# can take over its own unfinished run while any other job for the message
# stops. Unexpected errors (database restarting) are retried a couple of
# times; messages waiting too long are left to the team by the responder.
class AiAgents::ReplyJob < ApplicationJob
  queue_as :medium

  DEBOUNCE = 6.seconds

  retry_on ActiveRecord::ConnectionNotEstablished, ActiveRecord::Deadlocked, ActiveRecord::LockWaitTimeout,
           wait: 10.seconds, attempts: 3

  def perform(message_id)
    message = Message.find_by(id: message_id)
    return if message.nil? || message.account.suspended?

    channel = AiAgentChannel.active.find_by(account_id: message.account_id, inbox_id: message.inbox_id)
    return unless channel
    return AiAgents::SuggestionRequest.new(message.conversation).generate(trigger: message) if channel.suggests?

    AiAgents::ConversationResponder.new(message, job_id: job_id).perform
  end
end
