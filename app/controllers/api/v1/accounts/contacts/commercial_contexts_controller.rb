# The commercial panel of a conversation (CrmPipeline::Contacts::CommercialContextService).
class Api::V1::Accounts::Contacts::CommercialContextsController < Api::V1::Accounts::Contacts::BaseController
  def show
    authorize @contact, :show?
    render json: {
      payload: CrmPipeline::Contacts::CommercialContextService.new(
        account_user: Current.account_user, contact: @contact, conversation: conversation, deal_id: params[:deal_id]
      ).perform
    }
  end

  private

  # Only a conversation of this contact that the member may open is used to
  # pick the deal; anything else is ignored rather than leaking its links.
  def conversation
    return if params[:conversation_id].blank?

    candidate = Current.account.conversations.find_by(display_id: params[:conversation_id], contact_id: @contact.id)
    candidate if candidate && ConversationPolicy.new(pundit_user, candidate).show?
  end
end
