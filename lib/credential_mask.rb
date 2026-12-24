# Stored credentials never go back to the browser. The API answers with a mask, and a mask sent back
# in an update means "keep what is stored".
module CredentialMask
  DOTS = '••••••••'.freeze
  # The person has to copy this one into the Meta app.
  VISIBLE_KEYS = %w[webhook_verify_token].freeze

  module_function

  def mask(value)
    return value if value.blank?

    value.to_s.length >= 20 ? "#{DOTS}#{value.to_s.last(4)}" : DOTS
  end

  def masked?(value)
    value.is_a?(String) && value.start_with?(DOTS)
  end

  def mask_config(config)
    config.to_h { |key, value| [key, secret_key?(key) ? mask(value) : value] }
  end

  def secret_key?(key)
    VISIBLE_KEYS.exclude?(key.to_s) && key.to_s.match?(CredentialVault::SECRET_KEY)
  end
end
