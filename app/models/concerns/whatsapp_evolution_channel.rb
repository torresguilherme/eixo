# EIXO: the Evolution API provider for WhatsApp channels (pairing by QR code on
# an external Evolution server). Kept apart from Channel::Whatsapp so the
# upstream model stays close to Chatwoot's.
module WhatsappEvolutionChannel
  extend ActiveSupport::Concern

  included do
    scope :by_instance_name, lambda { |name|
      where(Arel::Nodes::InfixOperation.new('->>', arel_table[:provider_config], Arel::Nodes.build_quoted('instance_name')).eq(name))
    }
  end

  def evolution?
    provider == 'evolution'
  end

  # Fills the WhatsApp number once the device is paired. Evolution only exposes the
  # owner number when the instance is `open`, so this is a no-op until then.
  # Failures are logged instead of raised so a webhook or state read can finish.
  def sync_evolution_phone_number!
    return phone_number if phone_number.present?

    number = provider_service.owner_number
    update!(phone_number: number) if number.present?
    phone_number
  rescue StandardError => e
    Rails.logger.warn "[EVOLUTION] Could not capture the WhatsApp number for channel #{id}: #{e.message}"
    nil
  end

  # Merged by the database, so a webhook and the settings screen cannot erase each other's keys.
  # Skips the validations, which would call Evolution. Returns whether the state changed.
  def record_connection_state!(state, reason: nil)
    previous = provider_config.to_h.values_at('connection_state', 'connection_reason')
    data = { connection_state: state.to_s, connection_reason: reason&.to_s, connection_state_at: Time.current.iso8601 }
    self.class.where(id: id).update_all(['provider_config = provider_config || ?::jsonb', data.to_json]) # rubocop:disable Rails/SkipsModelValidations
    reload
    previous != [data[:connection_state], data[:connection_reason]]
  end

  # Asks Evolution for the state now. Without an answer the last known state stays.
  def refresh_connection_state!
    response = evolution_instance_service.connection_state
    state = response.parsed_response.dig('instance', 'state') if response.success? && response.parsed_response.is_a?(Hash)
    return if state.blank?

    # A read has no reason, so the one already known for this state is kept.
    config = provider_config.to_h
    record_connection_state!(state, reason: (config['connection_reason'] if config['connection_state'] == state))
    sync_evolution_phone_number! if state == 'open'
    state
  rescue StandardError => e
    Rails.logger.error "[EVOLUTION] Could not read the state of channel #{id}: #{e.class}"
    nil
  end

  def evolution_instance_service
    Whatsapp::Evolution::InstanceService.new(**provider_config.symbolize_keys.slice(:api_url, :api_key, :instance_name))
  end

  # provider_config minus the secrets that must never reach the frontend. Evolution
  # keeps its API key and webhook token server-side; the other providers expose
  # their config unchanged for backward compatibility.
  def provider_config_for_display
    config = (provider_config || {}).to_h
    return CredentialMask.mask_config(config) unless provider == 'evolution'

    config.except('api_url', 'api_key', 'webhook_token')
  end

  private

  # Releases the Evolution instance when the inbox is deleted so the WhatsApp
  # session doesn't leak on the external server. Failures are logged rather than
  # raised because the channel is already being removed.
  def delete_evolution_instance
    return unless evolution?

    evolution_instance_service.delete
  rescue StandardError => e
    Rails.logger.error "[EVOLUTION] Failed to delete instance for channel #{id}: #{e.message}"
  end
end
