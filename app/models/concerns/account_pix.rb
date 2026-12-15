module AccountPix
  extend ActiveSupport::Concern

  # The webhook signing secret is a server-only value: the account settings hash
  # is serialized to every member of the account, so the secret is kept in
  # +internal_attributes+, which is never rendered by the API. The receiver
  # fields, on the other hand, are not secret and may be read by members.
  WEBHOOK_SECRET_KEY = 'pix_webhook_secret'.freeze

  # Account-level Pix receiver and webhook signing secret. Only administrators
  # may change them, so new charges inherit a trusted payment destination and
  # webhook confirmations can be authenticated (see PixCharge and
  # Webhooks::PixController).
  included do
    store_accessor :settings, :pix_key, :pix_receiver_name, :pix_receiver_city
    validates :pix_key, length: { maximum: 255 }, allow_blank: true
    validates :pix_receiver_name, length: { maximum: 25 }, allow_blank: true
    validates :pix_receiver_city, length: { maximum: 15 }, allow_blank: true
  end

  def pix_webhook_secret
    (internal_attributes || {})[WEBHOOK_SECRET_KEY]
  end

  def pix_webhook_secret=(value)
    self.internal_attributes = (internal_attributes || {}).merge(WEBHOOK_SECRET_KEY => value)
  end

  # Creates the account-wide Pix webhook signing secret on first use, so an
  # administrator can copy it into their bank/automation. Rotating it
  # invalidates previously issued signatures.
  def generate_pix_webhook_secret
    return pix_webhook_secret if pix_webhook_secret.present?

    update!(pix_webhook_secret: SecureRandom.hex(32))
    pix_webhook_secret
  end

  # The token in the account's Banco Central-format webhook URL (see
  # Webhooks::PixBacenController). Derived from the signing secret, so rotating the secret
  # also retires the old URL.
  def pix_bacen_webhook_token
    return if pix_webhook_secret.blank?

    OpenSSL::HMAC.hexdigest('SHA256', pix_webhook_secret, "bacen:#{id}")[0, 40]
  end

  def pix_bacen_webhook_url
    token = pix_bacen_webhook_token
    return if token.blank?

    "#{ENV.fetch('FRONTEND_URL', '')}/webhooks/pix/bacen/#{id}/#{token}"
  end

  def rotate_pix_webhook_secret!
    update!(pix_webhook_secret: SecureRandom.hex(32))
    pix_webhook_secret
  end
end
