# Rewrites stored credentials in place: seal them, bring them back to plain text for an older version,
# or seal them again with a new key. One short row lock at a time, safe to stop and to run again.
# It never prints a value, and skips callbacks and validations, which would call the providers.
class Credentials::Migrator
  def seal
    raise ArgumentError, 'ENCRYPT_CHANNEL_CREDENTIALS and the encryption keys must be set' unless CredentialVault.enabled?

    each_record do |record, sealed, encrypted|
      changes = sealed.select { |column| pending?(record, column) }
      encrypted_pending = encrypted.any? { |column| record.read_attribute(column).present? && !record.encrypted_attribute?(column) }
      write(record, changes, encrypt: encrypted_pending)
    end
  end

  # Only what the previous version cannot read. Columns under `encrypts` stay as they are.
  def unseal
    CredentialVault.without_sealing do
      each_record { |record, sealed, _| write(record, sealed.select { |column| sealed?(record, column) }) }
    end
  end

  def rotate
    raise ArgumentError, 'ENCRYPT_CHANNEL_CREDENTIALS and the encryption keys must be set' unless CredentialVault.enabled?

    each_record do |record, sealed, encrypted|
      write(record, sealed.select { |column| sealed?(record, column) || pending?(record, column) },
            encrypt: encrypted.any? { |column| record.read_attribute(column).present? })
    end
  end

  # { 'Channel::Whatsapp.provider_config' => { sealed: 3, plain: 0, unreadable: 0 } }
  def status
    Credentials::Registry.each.with_object({}) do |(model, sealed, encrypted), report|
      (sealed + encrypted).each { |column| report["#{model.name}.#{column}"] = { sealed: 0, plain: 0, unreadable: 0 } }
      model.unscoped.find_each do |record|
        sealed.each { |column| tally(report["#{model.name}.#{column}"], sealed_state(record, column)) }
        encrypted.each { |column| tally(report["#{model.name}.#{column}"], encrypted_state(record, column)) }
      end
    end
  end

  private

  def each_record
    count = 0
    Credentials::Registry.each do |model, sealed, encrypted|
      model.unscoped.select(:id).find_each do |row|
        model.transaction do
          record = model.unscoped.lock.find_by(id: row.id)
          count += 1 if record && yield(record, sealed, encrypted)
        end
      end
    end
    count
  end

  def write(record, columns, encrypt: false)
    return false if columns.empty? && !encrypt

    values = columns.index_with { |column| plain(record, column) }
    record.update_columns(values) if values.any? # rubocop:disable Rails/SkipsModelValidations
    record.encrypt if encrypt
    true
  end

  # What goes through the column type again. InstallationConfig seals inside its own serialized value.
  def plain(record, column)
    return record.public_send(column) unless record.is_a?(InstallationConfig)

    { value: CredentialVault.seal(record.value) }.with_indifferent_access
  end

  def raw(record, column)
    return record.serialized_value[:value] if record.is_a?(InstallationConfig)

    value = record.read_attribute_before_type_cast(column)
    record.class.type_for_attribute(column).is_a?(SealedJson) && value.is_a?(String) ? JSON.parse(value) : value
  end

  def sealed?(record, column)
    secrets(record, column).any? { |value| CredentialVault.sealed?(value) }
  end

  def pending?(record, column)
    secrets(record, column).any? { |value| !CredentialVault.sealed?(value) }
  end

  def secrets(record, column)
    return [] if record.is_a?(InstallationConfig) && !InstallationConfig.secret?(record.name)

    value = raw(record, column)
    (value.is_a?(Hash) ? CredentialVault.secrets_in(value) : [value]).reject { |item| item.nil? || item == '' }
  end

  def sealed_state(record, column)
    return if secrets(record, column).empty?

    plain(record, column)
    pending?(record, column) ? :plain : :sealed
  rescue ActiveRecord::Encryption::Errors::Base
    :unreadable
  end

  def encrypted_state(record, column)
    return if record.read_attribute(column).blank?

    record.encrypted_attribute?(column) ? :sealed : :plain
  rescue ActiveRecord::Encryption::Errors::Base
    :unreadable
  end

  def tally(line, state)
    line[state] += 1 if state
  end
end
