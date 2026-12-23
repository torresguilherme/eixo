class Api::V1::Accounts::WebhooksController < Api::V1::Accounts::BaseController
  before_action :check_authorization
  before_action :fetch_webhook, only: [:update, :destroy, :test]

  def index
    @webhooks = Current.account.webhooks
  end

  def create
    @webhook = Current.account.webhooks.new(webhook_params)
    @webhook.save!
  end

  def update
    @webhook.update!(webhook_params)
  end

  def destroy
    @webhook.destroy!
    head :ok
  end

  # Calls the address right now with a harmless event, so whoever sets it up sees the answer.
  def test
    payload = { event: 'webhook_test', account: Current.account.webhook_data, sent_at: Time.current.iso8601 }
    Webhooks::AccountDelivery.new(@webhook, payload).perform
    render :update
  end

  private

  def webhook_params
    params.require(:webhook).permit(:inbox_id, :name, :url, subscriptions: [])
  end

  def fetch_webhook
    @webhook = Current.account.webhooks.find(params[:id])
  end
end
