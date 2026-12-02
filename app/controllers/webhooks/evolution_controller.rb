# Ingress for Evolution API webhooks. The instance is configured (by
# `Whatsapp::Evolution::ChannelCreationService`) to POST every subscribed event to
# `/webhooks/evolution/<instance_name>?webhook_token=<token>`.
#
# Evolution inboxes are created before the WhatsApp number is known, so the
# channel is resolved by the instance name. The token is compared in constant time
# and a missing/blank token is rejected, so an unauthenticated caller can never
# create messages or move message statuses.
class Webhooks::EvolutionController < ActionController::API
  def process_payload
    channel = Channel::Whatsapp.where(provider: 'evolution').by_instance_name(params[:instance_name]).first
    return head :unauthorized if channel.blank?
    return head :unauthorized unless valid_token?(channel)

    Webhooks::EvolutionEventsJob.perform_later(payload)
    head :ok
  end

  private

  def valid_token?(channel)
    expected_token = channel.provider_config.to_h['webhook_token'].to_s
    return false if expected_token.blank?

    ActiveSupport::SecurityUtils.secure_compare(params[:webhook_token].to_s, expected_token)
  end

  def payload
    params.to_unsafe_hash.except(:webhook_token, :controller, :action)
  end
end
