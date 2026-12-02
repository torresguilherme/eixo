# Handles the webhook events pushed by an Evolution API instance. Evolution sends
# each event with an `event` name, an `instance` name and a `data` payload:
#
#   messages.upsert    - an inbound (or device-sent) message
#   messages.update    - delivery/read status for a message Chatwoot sent
#   messages.delete    - a message deleted "for everyone" on WhatsApp
#   connection.update  - the WhatsApp session state (open/connecting/close)
#   qrcode.updated     - a new pairing QR was generated for the session
#
# The channel is resolved from the instance name embedded in the webhook URL, so
# no Meta-style payload parsing is involved.
class Webhooks::EvolutionEventsJob < ApplicationJob
  queue_as :low

  HANDLERS = {
    'messages.upsert' => :process_inbound_message,
    'messages.update' => :process_status_update,
    'messages.delete' => :process_deleted_message,
    'connection.update' => :process_connection_update,
    'qrcode.updated' => :process_qrcode_update
  }.freeze

  def perform(raw_params = {})
    params = raw_params.with_indifferent_access
    channel = Channel::Whatsapp.where(provider: 'evolution').by_instance_name(params[:instance_name]).first
    return if channel.blank?

    handler = HANDLERS[normalize_event(params[:event])]
    send(handler, channel, params) if handler
  end

  private

  # Evolution emits both `messages.upsert` and `MESSAGES_UPSERT` depending on the
  # version and delivery mode.
  def normalize_event(event)
    event.to_s.downcase.tr('_', '.')
  end

  def process_inbound_message(channel, params)
    key = (params.dig(:data, :key) || {}).with_indifferent_access
    # `fromMe: true` means the message was sent from the phone; outbound messages
    # are already recorded when Chatwoot sends them.
    return if ActiveModel::Type::Boolean.new.cast(key[:fromMe])

    Whatsapp::IncomingMessageEvolutionService.new(inbox: channel.inbox, params: params).perform
  end

  def process_status_update(channel, params)
    # Some releases deliver a single update, others an array.
    Array.wrap(params[:data]).each do |update|
      update = update.with_indifferent_access
      source_id = message_source_id(update)
      next if source_id.blank?

      status = map_status(update[:status])
      next if status.blank?

      message = channel.inbox.messages.find_by(source_id: source_id)
      next if message.blank?

      Messages::StatusUpdateService.new(message, status).perform
    end
  end

  # A message deleted "for everyone" on WhatsApp. Evolution reports the original
  # message key, so the stored message is emptied in place, mirroring how the
  # Instagram adapter handles unsent messages.
  def process_deleted_message(channel, params)
    source_id = message_source_id((params[:data] || {}).with_indifferent_access)
    return if source_id.blank?

    message = channel.inbox.messages.find_by(source_id: source_id)
    return if message.blank? || message.deleted

    I18n.with_locale(channel.account.locale) do
      message.attachments.destroy_all
      message.update!(content: I18n.t('conversations.messages.deleted'), deleted: true)
    end
  end

  def process_connection_update(channel, params)
    state = params.dig(:data, :state) || params.dig(:data, :connection)
    return if state.blank?

    update_connection_state(channel, state.to_s)
    # The number is only known after the device is paired.
    channel.sync_evolution_phone_number! if state.to_s == 'open'
  end

  # A new QR means the session is still waiting to be paired. The pairing UI reads
  # the QR from the REST API, so here we only refresh the observable state.
  def process_qrcode_update(channel, _params)
    update_connection_state(channel, 'connecting')
  end

  # update_column skips validations (which would call Evolution) and keeps the
  # connection state observable by the settings UI; the guard avoids rewriting
  # the same state when Evolution repeats an event.
  def update_connection_state(channel, state)
    config = channel.provider_config || {}
    return if config['connection_state'] == state

    channel.update_column(:provider_config, config.merge('connection_state' => state)) # rubocop:disable Rails/SkipsModelValidations
  end

  # Evolution reports the message id differently per event and release: upsert
  # events nest it under `key.id`, status updates flatten it to `keyId`, and
  # `messages.delete` sends the raw key fields so the id sits at the top level.
  def message_source_id(node)
    (node.dig(:key, :id).presence || node[:keyId].presence || node[:id].presence).to_s
  end

  def map_status(status)
    case status.to_s.upcase
    when 'READ', 'PLAYED' then 'read'
    when 'DELIVERY_ACK', 'SERVER_ACK' then 'delivered'
    end
  end
end
