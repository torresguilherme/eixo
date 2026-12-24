# A text column sealed at rest. It cannot be searched by value.
class SealedString < ActiveModel::Type::String
  def deserialize(value)
    super(CredentialVault.reveal(value))
  end

  def serialize(value)
    CredentialVault.seal(super)
  end

  # Each seal is different, so the stored text says nothing about a change.
  def changed_in_place?(raw_old_value, new_value)
    deserialize(raw_old_value) != new_value
  end
end
