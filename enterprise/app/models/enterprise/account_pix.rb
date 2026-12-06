module Enterprise::AccountPix
  extend ActiveSupport::Concern

  # Account-level Pix receiver and webhook signing secret. Only administrators
  # may change them, so new charges inherit a trusted payment destination and
  # webhook confirmations can be authenticated (see PixCharge and
  # Webhooks::PixController).
  included do
    store_accessor :settings, :pix_key, :pix_receiver_name, :pix_receiver_city, :pix_webhook_secret
    validates :pix_key, length: { maximum: 255 }, allow_blank: true
    validates :pix_receiver_name, length: { maximum: 25 }, allow_blank: true
    validates :pix_receiver_city, length: { maximum: 15 }, allow_blank: true
  end

  # Creates the account-wide Pix webhook signing secret on first use, so an
  # administrator can copy it into their bank/automation. Rotating it
  # invalidates previously issued signatures.
  def generate_pix_webhook_secret
    return pix_webhook_secret if pix_webhook_secret.present?

    update!(pix_webhook_secret: SecureRandom.hex(32))
    pix_webhook_secret
  end

  def rotate_pix_webhook_secret!
    update!(pix_webhook_secret: SecureRandom.hex(32))
    pix_webhook_secret
  end
end
