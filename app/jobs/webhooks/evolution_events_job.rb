# Handles the webhook events pushed by an Evolution API instance. Evolution sends
# each event with an `event` name, an `instance` name and a `data` payload:
#
#   messages.upsert    - an inbound (or device-sent) message
#   messages.update    - delivery/read status for a message Chatwoot sent
#   connection.update  - the WhatsApp session state (open/connecting/close)
#
# The channel is resolved from the phone number embedded in the webhook URL, so
# no Meta-style payload parsing is involved.
class Webhooks::EvolutionEventsJob < ApplicationJob
  queue_as :low

  def perform(raw_params = {})
    params = raw_params.with_indifferent_access
    channel = Channel::Whatsapp.find_by(phone_number: params[:phone_number])
    return if channel.blank? || channel.provider != 'evolution'

    case normalize_event(params[:event])
    when 'messages.upsert' then process_inbound_message(channel, params)
    when 'messages.update' then process_status_update(channel, params)
    when 'connection.update' then process_connection_update(channel, params)
    end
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
      source_id = update.dig(:key, :id).to_s
      next if source_id.blank?

      status = map_status(update[:status])
      next if status.blank?

      message = channel.inbox.messages.find_by(source_id: source_id)
      next if message.blank?

      Messages::StatusUpdateService.new(message, status).perform
    end
  end

  def process_connection_update(channel, params)
    state = params.dig(:data, :state) || params.dig(:data, :connection)
    return if state.blank?

    # update_column skips validations (which would call Evolution) and keeps the
    # connection state observable by the settings UI.
    channel.update_column(:provider_config, (channel.provider_config || {}).merge('connection_state' => state.to_s)) # rubocop:disable Rails/SkipsModelValidations
  end

  def map_status(status)
    case status.to_s.upcase
    when 'READ', 'PLAYED' then 'read'
    when 'DELIVERY_ACK', 'SERVER_ACK' then 'delivered'
    end
  end
end
