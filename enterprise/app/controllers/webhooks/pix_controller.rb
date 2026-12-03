# Ingress for Pix payment confirmations. A payment provider or an account
# automation POSTs to `/webhooks/pix/<webhook_token>` once the amount lands. The
# token identifies the charge and is random per charge, so a payer holding the
# public link cannot confirm a payment. The endpoint is idempotent because
# providers retry callbacks.
class Webhooks::PixController < ActionController::API
  def process_payload
    token = params[:webhook_token].to_s
    return head :unauthorized if token.blank?

    charge = PixCharge.find_by(webhook_token: token)
    return head :not_found if charge.blank?

    charge.confirm_payment!
    head :ok
  end
end
