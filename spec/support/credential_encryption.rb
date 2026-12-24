# Encryption keys are read at boot, and the test suite boots without them. This turns them on for one
# block, with made-up keys.
module CredentialEncryptionHelper
  def with_credential_encryption(primary_key: 'chave-ficticia-um', &)
    # Models decide on `encrypts` when they load. Load them before the keys look configured.
    Credentials::Registry.each.to_a
    config = ActiveRecord::Encryption.config
    # The readers raise while a key is missing.
    before = %i[@primary_key @deterministic_key @key_derivation_salt @support_unencrypted_data].map { |name| config.instance_variable_get(name) }
    configure_encryption(primary_key, 'chave-ficticia-deterministica', 'sal-ficticio', true)
    allow(Chatwoot).to receive(:encryption_configured?).and_return(true)
    with_modified_env(ENCRYPT_CHANNEL_CREDENTIALS: 'true', &)
  ensure
    configure_encryption(*before)
    allow(Chatwoot).to receive(:encryption_configured?).and_call_original
  end

  def configure_encryption(primary_key, deterministic_key, salt, unencrypted)
    config = ActiveRecord::Encryption.config
    config.primary_key = primary_key
    config.deterministic_key = deterministic_key
    config.key_derivation_salt = salt
    config.support_unencrypted_data = unencrypted
    ActiveRecord::Encryption.reset_default_context
  end
end

RSpec.configure { |config| config.include CredentialEncryptionHelper }
