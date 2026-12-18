# Wakes the AI agent of the inbox when a customer writes. Cheap checks only;
# the responder checks everything again before answering.
class AiAgentListener < BaseListener
  def message_created(event)
    message = extract_message_and_account(event)[0]
    return unless message.incoming? && !message.private?
    return unless AiAgentChannel.active.exists?(inbox_id: message.inbox_id)
    return if AiAccountSetting.paused?(message.account_id)

    AiAgents::ReplyJob.set(wait: AiAgents::ReplyJob::DEBOUNCE).perform_later(message.id)
  end
end
