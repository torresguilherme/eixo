# Ingress for Pix payment confirmations. A payment provider or an account
# automation POSTs to `/webhooks/pix/<webhook_token>` once the amount lands. The
# token identifies the charge, but it is not enough on its own: the request must
# also carry an HMAC-SHA256 signature computed with the account's Pix webhook
# secret over `"<timestamp>.<raw body>"`, so a leaked URL cannot confirm a
# payment. The endpoint is idempotent because providers retry callbacks.
class Webhooks::PixController < ActionController::API
  REPLAY_WINDOW = 5.minutes

  def process_payload
    token = params[:webhook_token].to_s
    return head :unauthorized if token.blank?

    charge = PixCharge.find_by(webhook_token: token)
    return head :not_found if charge.blank?
    return head :unauthorized unless valid_signature?(charge)

    charge.confirm_payment!
    head :ok
  end

  private

  def valid_signature?(charge)
    secret = charge.account.pix_webhook_secret
    return false if secret.blank?

    timestamp = request.headers['X-Pix-Timestamp'].to_s
    signature = request.headers['X-Pix-Signature'].to_s
    return false if timestamp.blank? || signature.blank?
    return false unless within_replay_window?(timestamp)

    expected = OpenSSL::HMAC.hexdigest('SHA256', secret, "#{timestamp}.#{request.raw_post}")
    ActiveSupport::SecurityUtils.secure_compare(expected, signature)
  end

  def within_replay_window?(timestamp)
    (Time.current.to_i - timestamp.to_i).abs <= REPLAY_WINDOW.to_i
  end
end
