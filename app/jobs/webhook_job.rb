class WebhookJob < ApplicationJob
  queue_as :medium

  # The outcome is already on the webhook when the attempts run out.
  retry_on(Webhooks::AccountDelivery::Unavailable, wait: :polynomially_longer, attempts: 4) { |_job, _error| nil }

  #  There are 3 types of webhooks, account, inbox and agent_bot
  def perform(url, payload, webhook_type = :account_webhook, secret: nil, **delivery)
    return deliver_to_account(delivery[:webhook_id], payload, delivery[:delivery_id]) if delivery[:webhook_id]

    Webhooks::Trigger.execute(url, payload, webhook_type, secret: secret, delivery_id: delivery[:delivery_id])
  end

  private

  def deliver_to_account(webhook_id, payload, delivery_id)
    webhook = Webhook.find_by(id: webhook_id)
    return if webhook.nil?

    code = Webhooks::AccountDelivery.new(webhook, payload, delivery_id: delivery_id).perform
    raise Webhooks::AccountDelivery::Unavailable, code if Webhooks::AccountDelivery::RETRYABLE_CODES.include?(code)
  end
end
