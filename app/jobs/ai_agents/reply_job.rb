# Answers a customer's message with the AI agent a few seconds after it
# arrives: customers often send several short messages in a row, and only the
# job of the last one answers (see AiAgents::ConversationResponder).
class AiAgents::ReplyJob < ApplicationJob
  queue_as :medium

  DEBOUNCE = 6.seconds

  def perform(message_id)
    message = Message.find_by(id: message_id)
    return if message.nil?

    AiAgents::ConversationResponder.new(message).perform
  end
end
