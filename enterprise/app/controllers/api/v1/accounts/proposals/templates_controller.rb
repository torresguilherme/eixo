class Api::V1::Accounts::Proposals::TemplatesController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::ProposalsFeatureGate
  include Concerns::FilterValues

  filter_values :kind, ProposalTemplate::KINDS.keys

  before_action -> { check_authorization(ProposalTemplate) }
  before_action :fetch_template, only: [:show, :update, :destroy]

  def index
    return render_invalid_filter_value if invalid_filter_value?

    @proposal_templates = filtered_templates
  end

  def show; end

  def create
    @proposal_template = Current.account.proposal_templates.create!(permitted_params)
  end

  def update
    @proposal_template.update!(permitted_params)
  end

  def destroy
    @proposal_template.destroy!
    head :ok
  end

  private

  def filtered_templates
    templates = Current.account.proposal_templates.ordered
    templates = templates.where(kind: params[:kind]) if params[:kind].present?
    templates = templates.where(active: true) if boolean_param(:active)
    templates
  end

  def fetch_template
    @proposal_template = Current.account.proposal_templates.find(params[:id])
  end

  def permitted_params
    params.require(:proposal_template).permit(:name, :kind, :body, :active, :position)
  end

  def boolean_param(key)
    return false if params[key].blank?

    ActiveModel::Type::Boolean.new.cast(params[key])
  end
end
