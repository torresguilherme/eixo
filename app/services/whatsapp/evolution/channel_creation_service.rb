# Provisions an Evolution API instance and the matching Chatwoot WhatsApp inbox.
#
# The Evolution server address and key come from the deployment
# (EVOLUTION_API_URL / EVOLUTION_API_KEY), so the pairing flow only asks for an
# inbox name: the WhatsApp number is filled in by
# `Channel::Whatsapp#sync_evolution_phone_number!` after the QR is scanned.
#
# Flow:
#   1. create the instance on Evolution (which also registers the webhook),
#   2. build + persist the `Channel::Whatsapp` with `provider: 'evolution'`,
#   3. create the inbox.
#
# The instance is created before the channel is saved because
# `Channel::Whatsapp#validate_provider_config` calls Evolution to confirm the
# instance exists. The returned QR code is handed to the frontend, which polls the
# connection state until WhatsApp reports the device as paired.
class Whatsapp::Evolution::ChannelCreationService
  WEBHOOK_PATH = 'webhooks/evolution'.freeze

  def initialize(account, inbox_name:, api_url: nil, api_key: nil)
    @account = account
    @inbox_name = inbox_name
    @api_url = api_url.presence || ENV.fetch('EVOLUTION_API_URL', nil)
    @api_key = api_key.presence || ENV.fetch('EVOLUTION_API_KEY', nil)
  end

  def perform
    validate_parameters!

    instance_response = instance_service.create(webhook_url: webhook_url)
    raise 'Failed to create the Evolution API instance' unless instance_response.success?

    channel = create_channel_with_inbox
    { channel: channel, qrcode: extract_qrcode(instance_response) }
  end

  private

  def validate_parameters!
    raise ArgumentError, 'Account is required' if @account.blank?
    raise ArgumentError, 'Inbox name is required' if @inbox_name.blank?
    raise ArgumentError, 'Evolution API URL is not configured' if @api_url.blank?
    raise ArgumentError, 'Evolution API key is not configured' if @api_key.blank?
  end

  def instance_service
    @instance_service ||= Whatsapp::Evolution::InstanceService.new(
      api_url: @api_url,
      api_key: @api_key,
      instance_name: instance_name
    )
  end

  def instance_name
    @instance_name ||= "chatwoot-#{@account.id}-#{SecureRandom.hex(4)}"
  end

  def webhook_token
    @webhook_token ||= SecureRandom.hex(16)
  end

  # Evolution reaches Chatwoot over the network. In the bundled compose that is
  # the internal `http://rails:3000`, while `FRONTEND_URL` stays browser-facing
  # (it also drives Active Storage attachment URLs). EVOLUTION_WEBHOOK_URL lets
  # both be correct at once and falls back to FRONTEND_URL otherwise.
  #
  # Evolution is addressed by instance name instead of phone number so the inbox
  # can be created before the device is paired.
  def webhook_url
    "#{webhook_base_url}/#{WEBHOOK_PATH}/#{instance_name}?webhook_token=#{webhook_token}"
  end

  def webhook_base_url
    ENV['EVOLUTION_WEBHOOK_URL'].presence || ENV.fetch('FRONTEND_URL', nil)
  end

  def create_channel_with_inbox
    ActiveRecord::Base.transaction do
      channel = Channel::Whatsapp.create!(
        account: @account,
        provider: 'evolution',
        provider_config: {
          api_url: @api_url,
          api_key: @api_key,
          instance_name: instance_name,
          webhook_token: webhook_token
        }
      )
      Inbox.create!(account: @account, name: @inbox_name, channel: channel)
      channel
    end
  end

  def extract_qrcode(response)
    parsed = response.parsed_response
    return unless parsed.is_a?(Hash)

    parsed['qrcode'] || parsed.dig('instance', 'qrcode')
  end
end
