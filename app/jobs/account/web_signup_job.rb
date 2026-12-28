class Account::WebSignupJob < ApplicationJob
  queue_as :default
  self.log_arguments = false

  PURPOSE = 'account_web_signup'.freeze

  def self.enqueue(attributes)
    payload = encryptor.encrypt_and_sign(attributes, purpose: PURPOSE, expires_in: 30.minutes)
    perform_later(payload)
  end

  def self.encryptor
    key = Rails.application.key_generator.generate_key(PURPOSE, ActiveSupport::MessageEncryptor.key_len('aes-256-gcm'))
    ActiveSupport::MessageEncryptor.new(key, cipher: 'aes-256-gcm', serializer: :json)
  end

  def perform(payload)
    return unless GlobalConfigService.account_signup_enabled?

    attributes = self.class.encryptor.decrypt_and_verify(payload, purpose: PURPOSE)&.symbolize_keys
    return unless attributes

    I18n.with_locale(attributes[:locale]) { process_signup(attributes) }
  end

  private

  def process_signup(attributes)
    user, account = AccountBuilder.new(**attributes).perform
    Account::BrandingEnrichmentJob.enqueue(account.id, user.email)
  rescue CustomExceptions::Account::UserExists
    send_recovery(attributes)
  rescue ActiveRecord::RecordInvalid => e
    raise unless e.record.is_a?(User) && e.record.errors.of_kind?(:email, :taken)

    send_recovery(attributes)
  rescue ActiveRecord::RecordNotUnique
    raise unless send_recovery(attributes)
  end

  def send_recovery(attributes)
    User.from_email(attributes.fetch(:email).strip)&.send_reset_password_instructions
  end
end
