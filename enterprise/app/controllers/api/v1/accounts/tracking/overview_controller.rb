class Api::V1::Accounts::Tracking::OverviewController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::TrackingFeatureGate

  before_action -> { authorize :tracking, :overview? }

  def index
    render json: Tracking::Overview.new(Current.account, days: params[:days]).as_json
  end
end
