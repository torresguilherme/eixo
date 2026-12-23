# Delivers one event to an account webhook and keeps the outcome on the webhook, so the
# settings screen can say whether the address is receiving. The error is stored as a code
# (never the response), and the screen translates it.
class Webhooks::AccountDelivery
  # The receiver is up but did not take the event (gateway in front of a restarting n8n,
  # rate limit). Trying again is safe. A timeout is not in this list: the receiver may have
  # processed the event, and a second call would run its automation twice.
  RETRYABLE_CODES = %w[http_429 http_502 http_503].freeze
  # A busy account delivers many events a second; a healthy webhook needs no write for each.
  HEALTHY_WRITE_INTERVAL = 1.minute

  NOTICE_INTERVAL = 1.day

  class Unavailable < StandardError; end

  def initialize(webhook, payload, delivery_id: SecureRandom.uuid)
    @webhook = webhook
    @payload = payload
    @delivery_id = delivery_id
  end

  # Returns nil when delivered, or the error code.
  def perform
    Webhooks::Trigger.new(@webhook.url, @payload, :account_webhook, secret: @webhook.secret, delivery_id: @delivery_id).deliver!
    record(nil)
  rescue StandardError => e
    Rails.logger.warn "Webhook #{@webhook.id} was not delivered: #{e.class.name} #{e.message}"
    record(error_code(e))
  end

  private

  def error_code(error)
    case error
    when SafeFetch::HttpError then "http_#{error.message.to_s[/\A\d{3}/]}"
    when SafeFetch::UnsafeUrlError, SafeFetch::InvalidUrlError then unknown_host?(error) ? 'unreachable' : 'address_not_allowed'
    else timeout?(error) ? 'timeout' : 'unreachable'
    end
  end

  def timeout?(error)
    [error, error.cause].any?(Timeout::Error)
  end

  def unknown_host?(error)
    error.cause.is_a?(SsrfFilter::UnresolvedHostname) || error.cause.is_a?(Resolv::ResolvError)
  end

  def record(code)
    notify_administrators if code && @webhook.last_delivery_error.present?
    # update_columns: this is bookkeeping, not a change someone made to the webhook.
    @webhook.update_columns(last_delivery_at: Time.current, last_delivery_error: code) if worth_writing?(code) # rubocop:disable Rails/SkipsModelValidations
    code
  end

  # From the second failure in a row, once a day: a single slip needs nobody's attention.
  def notify_administrators
    key = format(Redis::Alfred::WEBHOOK_FAILURE_NOTICE, webhook_id: @webhook.id)
    return unless Redis::Alfred.set(key, 1, nx: true, ex: NOTICE_INTERVAL)

    AdministratorNotifications::IntegrationsNotificationMailer.with(account: @webhook.account).webhook_failing(@webhook).deliver_later
  end

  def worth_writing?(code)
    return true if code != @webhook.last_delivery_error || @webhook.last_delivery_at.nil?

    @webhook.last_delivery_at < HEALTHY_WRITE_INTERVAL.ago
  end
end
