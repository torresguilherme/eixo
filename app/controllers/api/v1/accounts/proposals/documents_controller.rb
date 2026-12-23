class Api::V1::Accounts::Proposals::DocumentsController < Api::V1::Accounts::BaseController
  include ProposalsFeatureGate
  include FilterValues

  filter_values :kind, ProposalDocument::KINDS.keys

  before_action -> { check_authorization(ProposalDocument) }
  before_action :fetch_document, only: [:show, :update, :destroy]

  def index
    return render_invalid_filter_value if invalid_filter_value?

    @proposal_documents = filtered_documents
  end

  def show; end

  def create
    @proposal_document = Current.account.proposal_documents.create!(permitted_params)
  end

  def update
    @proposal_document.update!(permitted_params)
  end

  def destroy
    @proposal_document.destroy!
    head :ok
  end

  private

  def filtered_documents
    documents = visible_documents.ordered
    documents = documents.where(kind: params[:kind]) if params[:kind].present?
    documents = documents.where(proposal_id: params[:proposal_id]) if params[:proposal_id].present?
    documents = documents.where(contact_id: params[:contact_id]) if params[:contact_id].present?
    documents
  end

  def fetch_document
    @proposal_document = visible_documents.find(params[:id])
  end

  # A document follows the visibility of its deal and of its proposal.
  def visible_documents
    documents = Current.account.proposal_documents
    return documents if Current.account_user.administrator?

    deals = Current.account.deals.visible_to(Current.account_user).select(:id)
    proposals = Current.account.proposals.visible_to(Current.account_user).select(:id)
    documents.where(deal_id: nil).or(documents.where(deal_id: deals)).and(
      documents.where(proposal_id: nil).or(documents.where(proposal_id: proposals))
    )
  end

  def permitted_params
    params.require(:proposal_document).permit(
      :name, :kind, :content, :proposal_id, :proposal_template_id, :contact_id, :deal_id, :file
    )
  end
end
