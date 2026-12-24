# Thin HTTP client for the Evolution API instance lifecycle: create, pair (QR),
# read connection state, register the webhook and tear the instance down.
#
# It is intentionally independent from `Channel::Whatsapp` so the pairing flow can
# provision an instance before the channel row exists (the channel validation
# requires the instance to be reachable on Evolution).
class Whatsapp::Evolution::InstanceService
  # Events the adapter consumes. Mirrors the Evolution webhook event names
  # (https://doc.evolution-api.com/v2/en/configuration/webhooks). Outbound
  # messages are already recorded by Chatwoot when it sends them, so SEND_MESSAGE
  # is intentionally not subscribed.
  EVENTS = %w[QRCODE_UPDATED CONNECTION_UPDATE MESSAGES_UPSERT MESSAGES_UPDATE MESSAGES_DELETE].freeze
  # WhatsApp Web engine (Baileys). The Cloud API engine is a different integration
  # and is not what this adapter targets.
  INTEGRATION = 'WHATSAPP-BAILEYS'.freeze
  # Admins wait on these calls, so a stuck server must not hold a web worker.
  TIMEOUT = 20

  def initialize(api_url:, api_key:, instance_name: nil)
    @api_url = api_url.to_s.chomp('/')
    @api_key = api_key
    @instance_name = instance_name
  end

  attr_reader :instance_name

  def create(webhook_url:)
    http_post('/instance/create', instance_creation_body(webhook_url))
  end

  def connect
    http_get("/instance/connect/#{@instance_name}")
  end

  def connection_state
    http_get("/instance/connectionState/#{@instance_name}")
  end

  def set_webhook(webhook_url:)
    http_post("/webhook/set/#{@instance_name}", webhook: webhook_body(webhook_url))
  end

  def delete
    http_delete("/instance/delete/#{@instance_name}")
  end

  private

  def instance_creation_body(webhook_url)
    {
      instanceName: @instance_name,
      integration: INTEGRATION,
      qrcode: true,
      webhook: webhook_body(webhook_url)
    }
  end

  # Field names must match the Evolution `InstanceDto.webhook` shape: the server
  # reads `byEvents`/`base64` (not `webhookByEvents`/`webhookBase64`) and silently
  # ignores anything else, so `base64` is what makes inbound media arrive inline.
  def webhook_body(webhook_url)
    {
      enabled: true,
      url: webhook_url,
      byEvents: false,
      base64: true,
      events: EVENTS
    }
  end

  def headers
    { 'apikey' => @api_key, 'Content-Type' => 'application/json' }
  end

  def http_get(path)
    HTTParty.get("#{@api_url}#{path}", headers: headers, timeout: TIMEOUT)
  end

  def http_post(path, body)
    HTTParty.post("#{@api_url}#{path}", headers: headers, body: body.to_json, timeout: TIMEOUT)
  end

  def http_delete(path)
    HTTParty.delete("#{@api_url}#{path}", headers: headers, timeout: TIMEOUT)
  end
end
