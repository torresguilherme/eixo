# Admin-only endpoints that drive the Evolution pairing flow:
#
#   POST /api/v1/accounts/:account_id/evolution/instances          -> create instance + inbox, returns QR
#   GET  /api/v1/accounts/:account_id/evolution/instances/qrcode   -> refresh the QR for an inbox
#   GET  /api/v1/accounts/:account_id/evolution/instances/state    -> current WhatsApp connection state
#
# The Evolution server address and key come from EVOLUTION_API_URL /
# EVOLUTION_API_KEY; they are stored on the channel's provider_config and never
# echoed back (see Channel::Whatsapp#provider_config_for_display).
class Api::V1::Accounts::Evolution::InstancesController < Api::V1::Accounts::BaseController
  before_action :check_admin_authorization?
  before_action :fetch_channel, only: [:qrcode, :state]
  before_action :require_risk_acknowledgement, only: [:create]

  def create
    result = Whatsapp::Evolution::ChannelCreationService.new(
      Current.account,
      inbox_name: params[:inbox_name]
    ).perform
    InboxOutreachPolicy.for(result[:channel].inbox).update!(risk_acknowledged_at: Time.current, risk_acknowledged_by: Current.user)

    render json: {
      inbox_id: result[:channel].inbox.id,
      channel_id: result[:channel].id,
      qrcode: result[:qrcode]
    }, status: :created
  rescue ArgumentError, ActiveRecord::RecordInvalid => e
    render json: { error: e.message }, status: :unprocessable_entity
  rescue StandardError => e
    # The message can name the internal server, so only the class is logged and the admin reads our own text.
    Rails.logger.error "[EVOLUTION] Instance creation failed: #{e.class}"
    render json: { error: I18n.t('outreach.instance_creation_failed') }, status: :unprocessable_entity
  end

  def qrcode
    render json: { qrcode: extract_qrcode(whatsapp_channel.evolution_instance_service.connect), state: whatsapp_channel.refresh_connection_state! }
  end

  def state
    render json: { state: whatsapp_channel.refresh_connection_state! }
  end

  private

  def fetch_channel
    inbox = Current.account.inboxes.find(params[:inbox_id])
    channel = inbox.channel
    return if channel.is_a?(Channel::Whatsapp) && channel.evolution?

    render json: { error: 'Not an Evolution WhatsApp inbox' }, status: :not_found
  end

  def whatsapp_channel
    @whatsapp_channel ||= Current.account.inboxes.find(params[:inbox_id]).channel
  end

  # The person who connects confirms having read that this is not Meta's official API.
  def require_risk_acknowledgement
    return if ActiveModel::Type::Boolean.new.cast(params[:risk_acknowledged])

    render json: { error: I18n.t('outreach.risk_acknowledgement_required') }, status: :unprocessable_entity
  end

  def extract_qrcode(response)
    return unless response.success?

    parsed = response.parsed_response
    return unless parsed.is_a?(Hash)

    # v2 returns the payload at the root; some releases nest it under `qrcode`.
    parsed['qrcode'] || { code: parsed['code'], base64: parsed['base64'] }.compact
  end
end
