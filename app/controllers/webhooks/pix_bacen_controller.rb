# Ingress for Pix notifications in the Banco Central "API Pix" webhook format. The account's
# URL is registered once on the Pix key at the PSP; the PSP posts to it (or to it plus
# "/pix", as the standard appends) whenever a Pix lands. The URL carries a token derived from
# the account's Pix webhook secret, because most deployments cannot terminate the mTLS the
# standard uses; PSPs offer this "secret in the URL" mode for that case. Rotating the secret
# in the EIXO settings changes the URL.
class Webhooks::PixBacenController < ActionController::API
  def process_payload
    account = Account.find_by(id: params[:account_id])
    return head :unauthorized unless valid_token?(account)

    # Registration pings and other events without a Pix list are acknowledged, so the PSP
    # accepts the URL.
    Pix::BacenWebhookService.new(account: account, payload: params.to_unsafe_h).perform
    head :ok
  end

  private

  def valid_token?(account)
    expected = account&.pix_bacen_webhook_token
    expected.present? && ActiveSupport::SecurityUtils.secure_compare(expected, params[:token].to_s)
  end
end
