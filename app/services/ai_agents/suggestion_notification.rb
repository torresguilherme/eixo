module AiAgents::SuggestionNotification
  EVENT = 'ai_reply_suggestion.updated'.freeze

  module_function

  def deliver(conversation)
    tokens = (conversation.inbox.members.pluck(:pubsub_token) + conversation.account.administrators.pluck(:pubsub_token)).uniq
    ActionCableBroadcastJob.perform_later(tokens, EVENT, { account_id: conversation.account_id, id: conversation.display_id })
  end
end
