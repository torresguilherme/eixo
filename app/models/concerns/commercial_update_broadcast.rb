# Tells open dashboards that a contact's commercial state changed, so the
# conversation panel and the message status lines refresh without polling.
# The event carries ids only: each client re-reads through its own scoped
# endpoint, so nothing a member may not see travels over the socket.
module CommercialUpdateBroadcast
  extend ActiveSupport::Concern

  EVENT = 'commercial.updated'.freeze

  included do
    after_commit :broadcast_commercial_update, if: :commercial_change?
  end

  private

  # Overridden where only some columns matter.
  def commercial_change?
    true
  end

  def broadcast_commercial_update
    deal_ref = commercial_deal
    contact_ref = try(:contact_id) || deal_ref&.contact_id
    return if contact_ref.nil? && deal_ref.nil?

    ::ActionCableBroadcastJob.perform_later(
      ["account_#{account_id}"], EVENT, { account_id: account_id, contact_id: contact_ref, deal_id: deal_ref&.id }
    )
  end

  def commercial_deal
    is_a?(Deal) ? self : try(:deal)
  end
end
