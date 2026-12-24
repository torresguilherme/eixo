# Every column that keeps a credential EIXO has to read back. Passwords and login tokens are not
# here: they are stored as hashes.
module Credentials::Registry
  SEALED = {
    'Channel::Whatsapp' => %w[provider_config], 'Channel::Sms' => %w[provider_config], 'Channel::Email' => %w[provider_config],
    'Channel::TwilioSms' => %w[api_key_secret], 'Channel::Api' => %w[hmac_token], 'Channel::WebWidget' => %w[hmac_token],
    'Integrations::Hook' => %w[settings], 'InstallationConfig' => %w[serialized_value]
  }.freeze

  # Columns under `encrypts`. An older version reads them too, as long as it has the same keys.
  ENCRYPTED = %w[
    AgentBot CalendarConnection Channel::Api Channel::Email Channel::FacebookPage Channel::Instagram Channel::Line Channel::Sms
    Channel::Telegram Channel::Tiktok Channel::TwilioSms Channel::TwitterProfile Channel::Whatsapp ContactIdentity::SigningKey
    DataImport Integrations::Hook Shopify::CustomApp User Webhook
  ].freeze

  module_function

  def each
    return to_enum(:each) unless block_given?

    (SEALED.keys + ENCRYPTED).uniq.each do |name|
      model = name.constantize
      encrypted = ENCRYPTED.include?(name) ? model.encrypted_attributes.to_a.map(&:to_s) : []
      yield model, SEALED.fetch(name, []), encrypted
    end
  end
end
