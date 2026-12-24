# Adapter that lets a Chatwoot WhatsApp inbox talk to an external Evolution API
# server (https://doc.evolution-api.com). Evolution owns the WhatsApp session
# (Baileys/WhatsApp Web or the Cloud API engine), the QR pairing, the connection
# state and the webhooks; Chatwoot only sends/receives through its REST API.
#
# Config lives in `Channel::Whatsapp#provider_config`:
#   api_url       - base URL of the Evolution API server, e.g. http://evolution:8080
#   api_key       - Evolution global API key (sent in the `apikey` header)
#   instance_name - Evolution instance bound to this inbox
#
# The API key lives in the channel's provider_config, which is not encrypted in the database, and is
# never returned to the frontend (see WhatsappEvolutionChannel#provider_config_for_display).
class Whatsapp::Providers::EvolutionService < Whatsapp::Providers::BaseService
  # The profile lookup only enriches the contact, so it must never hold an inbound
  # message for Net::HTTP's 60s default when Evolution is slow or still unpaired.
  PROFILE_LOOKUP_TIMEOUT = 10
  STATE_TIMEOUT = 10
  SEND_TIMEOUT = 45

  def send_message(phone_number, message)
    @message = message
    deliver(phone_number, message)
  rescue Timeout::Error, SocketError, SystemCallError, OpenSSL::SSL::SSLError => e
    # The server may have sent it before the connection dropped. Failing here, instead of letting the
    # job run again, keeps the customer from receiving the same message twice.
    Rails.logger.error "[EVOLUTION] No answer while sending message #{message.id}: #{e.class}"
    message.update!(status: :failed, external_error: I18n.t('outreach.no_provider_answer', locale: message.account.locale))
    nil
  end

  def deliver(phone_number, message)
    if message.attachments.present?
      send_attachment_message(phone_number, message)
    elsif message.content_type == 'input_select'
      send_interactive_text_message(phone_number, message)
    else
      send_text_message(phone_number, message)
    end
  end

  # Evolution exposes no server-side template registry. WhatsApp Web (Baileys)
  # delivery is not restricted to approved templates, so the rendered template is
  # delivered as a plain text message to keep one-off campaigns working.
  def send_template(phone_number, _template_info, message)
    send_text_message(phone_number, message)
  end

  # Evolution/Baileys keeps no server-side template registry, so no CSAT template
  # can ever be reported as available. Returning the negative result keeps the
  # CSAT eligibility check from raising a NoMethodError.
  def get_template_status(_template_name)
    { success: false }
  end

  def sync_templates
    # Nothing to fetch; keep the channel timestamp fresh so schedulers stay quiet.
    whatsapp_channel.mark_message_templates_updated
  end

  # Validates that the Evolution server is reachable and the instance exists. The
  # connection itself (`open`/`connecting`) is driven by the QR pairing flow, so a
  # `connecting` instance is still a valid configuration.
  def validate_provider_config?
    return false if api_base_path.blank? || instance_name.blank? || api_headers['apikey'].blank?

    HTTParty.get("#{api_base_path}/instance/connectionState/#{instance_name}", headers: api_headers, timeout: STATE_TIMEOUT).success?
  rescue StandardError => e
    Rails.logger.error "[EVOLUTION] Connection state check failed: #{e.message}"
    false
  end

  # Evolution serves media as base64 through a POST endpoint, so media downloads
  # are handled by Whatsapp::IncomingMessageEvolutionService instead of a GET on
  # this URL. Kept for interface parity with the other providers.
  def media_url(_media_id)
    "#{api_base_path}/chat/getBase64FromMediaMessage/#{instance_name}"
  end

  # Reads the number paired with the instance. Evolution only returns it on
  # `/instance/fetchInstances` once the connection is `open`.
  def owner_number
    url = "#{api_base_path}/instance/fetchInstances?instanceName=#{instance_name}"
    response = HTTParty.get(url, headers: api_headers, timeout: STATE_TIMEOUT)
    return unless response.success?

    instance = Array.wrap(response.parsed_response).first
    return if instance.blank?

    (instance['number'] || instance['ownerJid'].to_s.split('@').first).presence
  end

  # Reads a contact's WhatsApp profile from Evolution. The message webhook only
  # carries the contact's own `pushName`, so the name saved in the address book
  # and the profile picture have to be looked up here. Returns `{ name:, picture: }`
  # with blank values dropped, or nil when Evolution has no profile for the number.
  def fetch_contact_profile(phone_number)
    number = normalized_number(phone_number)
    return if number.blank?

    response = HTTParty.post(
      "#{api_base_path}/chat/fetchProfile/#{instance_name}",
      headers: api_headers,
      body: { number: number }.to_json,
      timeout: PROFILE_LOOKUP_TIMEOUT
    )
    return unless response.success?

    parsed = response.parsed_response
    return unless parsed.is_a?(Hash)

    { name: parsed['name'].presence, picture: parsed['picture'].presence || parsed['profilePictureUrl'].presence }.compact.presence
  rescue StandardError => e
    Rails.logger.error "[EVOLUTION] Could not fetch the contact profile on channel #{whatsapp_channel.id}: #{e.class}"
    nil
  end

  def api_headers
    { 'apikey' => provider_config['api_key'], 'Content-Type' => 'application/json' }
  end

  def error_message(response)
    parsed = response.parsed_response
    return if parsed.blank?

    extract_error_message(parsed) || parsed.to_s
  end

  private

  def provider_config
    whatsapp_channel.provider_config || {}
  end

  def api_base_path
    provider_config['api_url'].to_s.chomp('/')
  end

  def instance_name
    provider_config['instance_name']
  end

  def post_message(endpoint, body)
    HTTParty.post("#{api_base_path}/message/#{endpoint}/#{instance_name}", headers: api_headers, timeout: SEND_TIMEOUT, body: body.to_json)
  end

  def send_text_message(phone_number, message)
    response = post_message('sendText', number: normalized_number(phone_number), text: message.outgoing_content)

    process_response(response, message)
  end

  def send_attachment_message(phone_number, message)
    attachment = message.attachments.first
    media_type = %w[image video audio].include?(attachment.file_type) ? attachment.file_type : 'document'
    body = {
      number: normalized_number(phone_number),
      mediatype: media_type,
      media: attachment_base64(attachment),
      fileName: attachment.file.filename.to_s
    }
    caption = message.outgoing_content
    body[:caption] = caption if media_type != 'audio' && caption.present?

    response = post_message('sendMedia', body)

    process_response(response, message)
  end

  # Evolution only accepts a media URL whose host is a public domain; Chatwoot's
  # internal Active Storage URLs (`http://rails:3000/...`) fail its `isURL` check.
  # Sending the bytes inline as base64 works regardless of network reachability.
  def attachment_base64(attachment)
    attachment.file.blob.open do |file|
      Base64.strict_encode64(file.read)
    end
  end

  def send_interactive_text_message(phone_number, message)
    items = message.content_attributes['items']

    response = if use_list_payload?(items)
                 send_list_message(phone_number, message, items)
               else
                 send_button_message(phone_number, message, items)
               end

    process_response(response, message)
  end

  def send_button_message(phone_number, message, items)
    buttons = items.map do |item|
      { type: 'reply', displayText: item['title'] || item[:title], id: item['value'] || item[:value] }
    end

    post_message(
      'sendButtons',
      number: normalized_number(phone_number),
      title: I18n.t('conversations.messages.whatsapp.list_button_label'),
      description: message.outgoing_content,
      buttons: buttons
    )
  end

  def send_list_message(phone_number, message, items)
    rows = create_rows(items).map do |row|
      { title: row['title'], description: row['description'], rowId: row['id'] }
    end

    post_message(
      'sendList',
      number: normalized_number(phone_number),
      title: I18n.t('conversations.messages.whatsapp.list_button_label'),
      description: message.outgoing_content,
      buttonText: I18n.t('conversations.messages.whatsapp.list_button_label'),
      sections: [{ title: message.outgoing_content, rows: rows }]
    )
  end

  # Evolution returns `{ "key": { "id": "..." } }` on success; anything else is an
  # error whose message is attached to the outgoing message so agents can see why.
  def process_response(response, message)
    parsed = response.parsed_response

    if response.success? && parsed.is_a?(Hash) && parsed['key'].present?
      parsed.dig('key', 'id')
    else
      handle_error(response, message)
      nil
    end
  end

  # Evolution error bodies vary: `error` may be a nested object or a plain string
  # (e.g. `{"status":400,"error":"Bad Request","response":{"message":["..."]}}`),
  # and `response.message` may be an array, so each candidate is fetched
  # defensively and the result flattened into a single string.
  def extract_error_message(parsed)
    return unless parsed.is_a?(Hash)

    message = dig_message(parsed, 'response', 'message').presence ||
              parsed['message'].presence ||
              dig_message(parsed, 'error', 'message').presence ||
              (parsed['error'] if parsed['error'].is_a?(String))
    Array.wrap(message).join(', ').presence
  end

  def dig_message(hash, *keys)
    value = keys.reduce(hash) do |node, key|
      break nil unless node.is_a?(Hash)

      node[key]
    end
    value if value.is_a?(String) || value.is_a?(Array)
  end

  # Evolution expects digits with country code and no `+` or separators.
  def normalized_number(phone_number)
    phone_number.to_s.gsub(/\D/, '')
  end
end

Whatsapp::Providers::EvolutionService.prepend_mod_with('Whatsapp::Providers::EvolutionService')
