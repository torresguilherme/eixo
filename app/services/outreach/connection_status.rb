# What EIXO really knows about a WhatsApp connection. Providers that do not report a state say so;
# nothing here estimates the chance of a ban.
class Outreach::ConnectionStatus
  DOWN = %w[disconnected auth_required restricted].freeze

  def initialize(inbox)
    @channel = inbox.channel
  end

  def kind
    return 'unofficial' if unofficial?

    @channel.try(:provider) == 'whatsapp_cloud' ? 'official' : 'official_partner'
  end

  def state
    return evolution_state if unofficial?

    @channel.try(:reauthorization_required?) ? 'auth_required' : 'not_reported'
  end

  def down?
    unofficial? && DOWN.include?(evolution_state)
  end

  def checked_at
    unofficial? ? config['connection_state_at'] : @channel.try(:phone_number_health_checked_at)&.iso8601
  end

  private

  def unofficial?
    @channel.try(:evolution?) == true
  end

  def config
    @channel.provider_config.to_h
  end

  def evolution_state
    case config['connection_state']
    when 'open' then 'connected'
    when 'connecting' then config['connection_reason'] == 'qrcode' ? 'auth_required' : 'unstable'
    when 'close' then closed_state
    else 'not_reported'
    end
  end

  # Codes WhatsApp Web closes a session with: 401 the device was logged out, 403 access was denied.
  def closed_state
    { '401' => 'auth_required', '403' => 'restricted' }.fetch(config['connection_reason'].to_s, 'disconnected')
  end
end
