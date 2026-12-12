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

  # provider_config minus the secrets that must never reach the frontend. Evolution
  # keeps its API key and webhook token server-side; the other providers expose
  # their config unchanged for backward compatibility.
  def provider_config_for_display
    config = (provider_config || {}).to_h
    return config unless provider == 'evolution'

    config.except('api_key', 'webhook_token')
  end

  private

  # Releases the Evolution instance when the inbox is deleted so the WhatsApp
  # session doesn't leak on the external server. Failures are logged rather than
  # raised because the channel is already being removed.
  def delete_evolution_instance
    return unless evolution?

    Whatsapp::Evolution::InstanceService.new(
      api_url: provider_config['api_url'],
      api_key: provider_config['api_key'],
      instance_name: provider_config['instance_name']
    ).delete
  rescue StandardError => e
    Rails.logger.error "[EVOLUTION] Failed to delete instance for channel #{id}: #{e.message}"
  end
end
