class Api::V1::Accounts::Deals::DealConversationsController < Api::V1::Accounts::BaseController
  include CrmPipelineFeatureGate

  before_action :check_authorization
  before_action :fetch_deal
  before_action :fetch_deal_conversation, only: [:destroy]

  def index
    @deal_conversations = visible_links.includes(:conversation)
  end

  def create
    if params[:conversation_display_id].blank? && params[:conversation_id].blank?
      return render_could_not_create_error(I18n.t('errors.crm_pipeline.conversation_id_required'))
    end

    @deal_conversation = CrmPipeline::Deals::AssociateConversationService.new(
      deal: @deal,
      conversation_id: conversation_to_link.id
    ).perform
  end

  def destroy
    CrmPipeline::Deals::DissociateConversationService.new(
      deal: @deal,
      conversation_id: @deal_conversation.conversation_id
    ).perform
    head :ok
  end

  private

  def fetch_deal
    @deal = Current.account.deals.visible_to(Current.account_user).find(params[:deal_id])
  end

  def fetch_deal_conversation
    @deal_conversation = visible_links.find(params[:id])
  end

  def conversation_to_link
    if params[:conversation_display_id].present?
      visible_conversations.find_by!(display_id: params[:conversation_display_id])
    else
      visible_conversations.find(params[:conversation_id])
    end
  end

  def visible_links
    @deal.deal_conversations.where(conversation_id: visible_conversations.select(:id))
  end

  def visible_conversations
    account = Current.account
    Conversations::PermissionFilterService.new(account.conversations, Current.user, account).perform
  end
end
