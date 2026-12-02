class Api::V1::Accounts::Tracking::AttributionController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::TrackingFeatureGate

  before_action -> { authorize :tracking, :attribute? }

  def create
    contact = Current.account.contacts.find(params[:contact_id])
    touchpoint = Tracking::AttributionService.new(contact).attribute_manually(
      source: params[:source],
      medium: params[:medium],
      campaign: params[:campaign]
    )

    return render_invalid_attribution if touchpoint.blank?

    render json: {
      payload: {
        contact_id: contact.id,
        source: touchpoint.source,
        medium: touchpoint.medium,
        campaign: touchpoint.campaign
      }
    }
  end

  private

  def render_invalid_attribution
    render json: { error: 'Provide a source or campaign to attribute the contact.' }, status: :unprocessable_entity
  end
end
