# A jsonb column whose secret keys are sealed at rest. Records see the plain values, SQL keeps
# reading the other keys.
class SealedJson < ActiveRecord::ConnectionAdapters::PostgreSQL::OID::Jsonb
  def deserialize(value)
    CredentialVault.reveal_hash(super)
  end

  def serialize(value)
    super(CredentialVault.seal_hash(value))
  end
end
