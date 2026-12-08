# Returns on-demand AI suggestions for a deal's fields. It only ever reads: the response is a set
# of proposed values the frontend drops into the edit form, and the rep saves what they accept
# through the normal update endpoint.
class Api::V1::Accounts::Deals::SuggestionsController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::CrmPipelineFeatureGate
  include Concerns::CrmPipelineErrorHandler

  before_action :check_authorization
  before_action :fetch_deal
  before_action :ensure_captain_enabled

  def create
    @suggestions = CrmPipeline::Deals::FieldSuggestionService.new(deal: @deal).perform
  end

  private

  # Suggestions read a Deal and feed the edit form, so they reuse the Deal policy (admin or agent).
  def check_authorization
    authorize(Deal, :suggest?)
  end

  def fetch_deal
    @deal = Current.account.deals.find(params[:id])
  end

  # The CRM pipeline gate is covered by the concern; field suggestions additionally need the
  # captain integration. The button is hidden without it, but the endpoint does not trust the
  # client and refuses the call instead of silently returning nothing.
  def ensure_captain_enabled
    return if Current.account.feature_enabled?('captain_integration')

    render_could_not_create_error(I18n.t('errors.crm_pipeline.captain_integration_required'))
  end
end
