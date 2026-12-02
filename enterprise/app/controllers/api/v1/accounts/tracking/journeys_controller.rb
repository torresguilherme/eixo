class Api::V1::Accounts::Tracking::JourneysController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::TrackingFeatureGate

  before_action -> { authorize :tracking, :journeys? }

  def index
    render json: Tracking::Journeys.new(Current.account, limit: params[:limit]).as_json
  end
end
