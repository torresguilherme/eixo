# Seals credentials that live inside JSON columns, where `encrypts` cannot leave the other keys
# readable by SQL. The cipher, key derivation and rotation are Active Record Encryption's own (AES-256-GCM).
#
# Reading always works for both forms. Writing seals only with ENCRYPT_CHANNEL_CREDENTIALS=true, so a
# new version can be deployed, and rolled back, before any row changes. See docs/CRIPTOGRAFIA_CREDENCIAIS.md.
module CredentialVault
  PREFIX = 'eixo:enc:v1:'.freeze
  SECRET_KEY = /token|secret|password|credential|private_key|access_key|api_?key\z|verification_pin/i

  thread_mattr_accessor :sealing_disabled

  class << self
    def enabled?
      !sealing_disabled && Chatwoot.encryption_configured? && ENV.fetch('ENCRYPT_CHANNEL_CREDENTIALS', nil) == 'true'
    end

    def without_sealing
      previous = sealing_disabled
      self.sealing_disabled = true
      yield
    ensure
      self.sealing_disabled = previous
    end

    def sealed?(value)
      value.is_a?(String) && value.start_with?(PREFIX)
    end

    def seal(value)
      return value if !enabled? || value.nil? || value == '' || sealed?(value)

      PREFIX + ActiveRecord::Encryption.encryptor.encrypt(value.to_json, key_provider: key_provider)
    end

    # Fails closed: a value that cannot be decrypted raises instead of reaching a provider as text.
    def reveal(value)
      return value unless sealed?(value)

      JSON.parse(ActiveRecord::Encryption.encryptor.decrypt(value.delete_prefix(PREFIX), key_provider: key_provider))
    end

    def seal_hash(value)
      walk(value) { |key, item| key.match?(SECRET_KEY) ? seal(item) : item }
    end

    def reveal_hash(value)
      walk(value) { |_key, item| reveal(item) }
    end

    # The values under secret keys, at any depth.
    def secrets_in(value)
      return [] unless value.is_a?(Hash)

      value.flat_map { |key, item| key.to_s.match?(SECRET_KEY) ? [item] : secrets_in(item) }
    end

    private

    def walk(value, &)
      return value unless value.is_a?(Hash)

      value.to_h do |key, item|
        changed = yield(key.to_s, item)
        [key, changed.equal?(item) ? walk(item, &) : changed]
      end
    end

    def key_provider
      ActiveRecord::Encryption.key_provider
    end
  end
end
