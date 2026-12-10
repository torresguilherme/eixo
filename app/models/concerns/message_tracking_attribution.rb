# A ZFxxxxx code in an inbound message ties the contact back to a tracking
# link. Attribution runs after commit so a failure never blocks the message.
module MessageTrackingAttribution
  extend ActiveSupport::Concern

  included do
    after_create_commit :attribute_tracking_origin, if: :tracking_attribution_candidate?
  end

  private

  def tracking_attribution_candidate?
    incoming? && !private? && content.present? &&
      content.match?(Tracking::AttributionService::REF_PATTERN) &&
      conversation.account.feature_enabled?('tracking')
  end

  def attribute_tracking_origin
    contact = conversation.contact
    return if contact.blank?

    Tracking::AttributionService.new(contact).attribute_from_text(content)
  rescue StandardError => e
    Rails.logger.error "[Tracking] attribution failed for message #{id}: #{e.message}"
  end
end
