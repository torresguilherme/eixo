class Api::V1::Accounts::Tracking::CampaignsController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::TrackingFeatureGate
  include Concerns::FilterValues

  filter_values :status, TrackingCampaign::STATUSES

  before_action -> { check_authorization(TrackingCampaign) }
  before_action :fetch_campaign, only: [:show, :update, :destroy]

  def index
    return render_invalid_filter_value if invalid_filter_value?

    @tracking_campaigns = filtered_campaigns
  end

  def show; end

  def create
    @tracking_campaign = Current.account.tracking_campaigns.create!(permitted_params)
  end

  def update
    @tracking_campaign.update!(permitted_params)
  end

  def destroy
    @tracking_campaign.destroy!
    head :ok
  end

  private

  def filtered_campaigns
    campaigns = Current.account.tracking_campaigns.ordered
    campaigns = campaigns.where(status: params[:status]) if params[:status].present?
    campaigns = campaigns.where(provider: params[:provider]) if params[:provider].present?
    campaigns
  end

  def fetch_campaign
    @tracking_campaign = Current.account.tracking_campaigns.find(params[:id])
  end

  def permitted_params
    params.require(:tracking_campaign).permit(
      :name, :provider, :external_id, :objective, :status, :budget, :spend,
      :currency, :start_date, :end_date, :utm_source, :utm_medium,
      :utm_campaign, :data_source, :is_paid
    )
  end
end
