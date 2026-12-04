class Api::V1::Accounts::Tracking::LinksController < Api::V1::Accounts::EnterpriseAccountsController
  include Concerns::TrackingFeatureGate

  before_action -> { check_authorization(TrackingLink) }
  before_action :fetch_link, only: [:show, :update, :destroy]

  def index
    @tracking_links = filtered_links
  end

  def show
    @recent_clicks = @tracking_link.tracking_clicks.order(created_at: :desc).limit(50)
  end

  def create
    @tracking_link = TrackingLink.create_with_unique_slug!(permitted_params.to_h.merge(account: Current.account))
  end

  def update
    @tracking_link.update!(permitted_params)
  end

  def destroy
    @tracking_link.destroy!
    head :ok
  end

  private

  def filtered_links
    links = Current.account.tracking_links.ordered.includes(:tracking_campaign)
    links = links.where(active: true) if boolean_param(:active)
    links = links.where(tracking_campaign_id: params[:tracking_campaign_id]) if params[:tracking_campaign_id].present?
    links
  end

  def fetch_link
    @tracking_link = Current.account.tracking_links.find(params[:id])
  end

  def permitted_params
    params.require(:tracking_link).permit(
      :name, :slug, :source, :medium, :campaign, :content, :term, :message,
      :whatsapp_number, :investment, :active, :tracking_campaign_id
    )
  end

  def boolean_param(key)
    return false if params[key].blank?

    ActiveModel::Type::Boolean.new.cast(params[key])
  end
end
