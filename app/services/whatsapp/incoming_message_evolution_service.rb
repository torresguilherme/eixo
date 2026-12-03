# Turns Evolution API webhook payloads into Chatwoot messages by adapting them to
# the Meta-style shape the shared WhatsApp pipeline already understands
# (`{ messages: [...], contacts: [...] }`). Reusing `IncomingMessageBaseService`
# keeps contact/conversation resolution, dedup locking and identifier syncing
# identical to the other providers.
#
# Evolution is configured with `webhookBase64: true`, so media arrives inline as
# base64 instead of a downloadable URL. `download_attachment_file` is therefore
# overridden to decode that payload into a Tempfile.
class Whatsapp::IncomingMessageEvolutionService < Whatsapp::IncomingMessageService
  # Evolution keys its media under `<type>Message`; map them to the message types
  # the base pipeline switches on. `ptvMessage` is WhatsApp's round video note.
  MEDIA_MESSAGE_KEYS = {
    'imageMessage' => 'image',
    'videoMessage' => 'video',
    'audioMessage' => 'audio',
    'documentMessage' => 'document',
    'stickerMessage' => 'sticker',
    'ptvMessage' => 'video'
  }.freeze

  # Baileys nests some messages in a container whose real payload sits under
  # `message` (view-once media, disappearing messages, documents with a caption).
  # Unwrapping it lets the detection below see the underlying node instead of
  # producing an empty "text" message.
  CONTAINER_MESSAGE_KEYS = %w[
    ephemeralMessage
    viewOnceMessage
    viewOnceMessageV2
    viewOnceMessageV2Extension
    documentWithCaptionMessage
  ].freeze

  # Human-readable text carried by non-plain messages (business templates,
  # button/list replies). Picked in order so the first non-blank wins.
  TEXT_SOURCES = [
    [:conversation],
    %i[extendedTextMessage text],
    %i[templateMessage hydratedTemplate hydratedContentText],
    %i[buttonsMessage contentText],
    %i[buttonsMessage headerText],
    %i[interactiveMessage body text],
    %i[listMessage description],
    %i[listMessage title],
    %i[buttonsResponseMessage selectedDisplayText],
    %i[templateButtonReplyMessage selectedDisplayText],
    %i[listResponseMessage title]
  ].freeze

  private

  def processed_params
    @processed_params ||= transformed_params
  end

  def transformed_params
    data = (params[:data] || {}).with_indifferent_access
    key = (data[:key] || {}).with_indifferent_access
    message_node = (data[:message] || {}).with_indifferent_access
    from = key[:remoteJid].to_s.split('@').first

    {
      messages: [build_message(data, key, message_node, from)],
      contacts: [{ wa_id: from, profile: { name: data[:pushName] }.compact }]
    }.with_indifferent_access
  end

  def build_message(data, key, message_node, from)
    message_node = unwrap_message(message_node)
    message = { id: key[:id].to_s, from: from, timestamp: data[:messageTimestamp].to_s }
    media_type, media_node = detect_media(message_node)

    if media_type
      message[:type] = media_type
      base64 = extract_base64(data, media_node)
      message[media_type] = base64.present? ? media_node.merge(base64: base64) : media_node
    else
      message[:type] = 'text'
      message[:text] = { body: extract_text(message_node) }
    end

    message.with_indifferent_access
  end

  def detect_media(message_node)
    MEDIA_MESSAGE_KEYS.each do |node_key, type|
      node = message_node[node_key]
      return [type, node.with_indifferent_access] if node.present?
    end
    [nil, nil]
  end

  def extract_text(message_node)
    TEXT_SOURCES.each do |path|
      value = message_node.dig(*path)
      return value if value.present?
    end
    ''
  end

  def unwrap_message(message_node)
    CONTAINER_MESSAGE_KEYS.each do |container_key|
      container = message_node[container_key]
      next if container.blank?

      inner = container[:message] || container
      return unwrap_message(inner.with_indifferent_access)
    end
    message_node
  end

  # Depending on the Evolution release the base64 sits on the media node or on
  # the enclosing `message` object.
  def extract_base64(data, media_node)
    media_node[:base64] || data[:message]&.dig(:base64)
  end

  def download_attachment_file(attachment_payload)
    base64 = attachment_payload[:base64]
    return if base64.blank?

    decoded = Base64.decode64(base64)
    filename = attachment_payload[:fileName].presence || attachment_payload[:filename].presence || 'attachment'
    content_type = attachment_payload[:mimetype].presence || 'application/octet-stream'

    file = Tempfile.new([File.basename(filename, '.*'), File.extname(filename)])
    file.binmode
    file.write(decoded)
    file.rewind
    define_attachment_metadata(file, filename, content_type)
    file
  end

  def define_attachment_metadata(file, filename, content_type)
    file.define_singleton_method(:original_filename) { filename }
    file.define_singleton_method(:content_type) { content_type }
  end
end
