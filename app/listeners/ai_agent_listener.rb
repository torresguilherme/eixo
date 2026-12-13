# Wakes the inbox's AI agent when a customer writes.
class AiAgentListener < BaseListener
  def message_created(event)
    message = extract_message_and_account(event)[0]
    return unless message.incoming? && !message.private?
    return unless AiAgent.enabled.exists?(inbox_id: message.inbox_id)

    AiAgents::ReplyJob.set(wait: AiAgents::ReplyJob::DEBOUNCE).perform_later(message.id)
  end
end
