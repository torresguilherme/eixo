# Ingress for Evolution API webhooks. The instance is configured (by
# `Whatsapp::Evolution::ChannelCreationService`) to POST every subscribed event to
# `/webhooks/evolution/<phone_number>?webhook_token=<token>`.
#
# The token is compared in constant time and a missing/blank token is rejected, so
# an unauthenticated caller can never create messages or move message statuses.
class Webhooks::EvolutionController < ActionController::API
  def process_payload
    channel = Channel::Whatsapp.find_by(phone_number: params[:phone_number])
    return head :unauthorized if channel.blank? || channel.provider != 'evolution'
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
