class CrmPipeline::Deals::DissociateConversationService
  pattr_initialize [:deal!, :conversation_id!]

  def perform
    deal.deal_conversations.find_by!(conversation_id: conversation_id).destroy!
  end
end
