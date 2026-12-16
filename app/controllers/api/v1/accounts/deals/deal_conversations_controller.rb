class Api::V1::Accounts::Deals::DealConversationsController < Api::V1::Accounts::BaseController
  include CrmPipelineFeatureGate

  before_action :check_authorization
  before_action :fetch_deal
  before_action :fetch_deal_conversation, only: [:destroy]

  def index
    @deal_conversations = @deal.deal_conversations.includes(:conversation)
  end

  def create
    return render_could_not_create_error(I18n.t('errors.crm_pipeline.conversation_id_required')) if params[:conversation_id].blank?

    @deal_conversation = CrmPipeline::Deals::AssociateConversationService.new(
      deal: @deal,
      conversation_id: params[:conversation_id]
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
    @deal_conversation = @deal.deal_conversations.find(params[:id])
  end
end
