class CrmPipeline::Deals::AssociateConversationService
  pattr_initialize [:deal!, :conversation_id!]

  def perform
    conversation = deal.account.conversations.find(conversation_id)
    deal.deal_conversations.create!(account: deal.account, conversation: conversation)
  end
end
