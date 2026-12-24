# Campaigns send straight to the provider, without a message record, so they have their own door
# with the same rules. A refusal skips the contact; a stopped channel holds the whole campaign.
class Outreach::CampaignGate
  class Hold < StandardError; end

  HOLDS = %i[paused disconnected outside_hours daily_limit new_contact_limit].freeze

  pattr_initialize [:campaign!]

  # Yields only when this contact may receive the campaign. The block sends it and answers with the
  # provider's id, or with what went wrong (see Outreach::FailureKind).
  def deliver(contact)
    return unless pass?(contact)

    result = yield
    Outreach::Delivery.new(rules.dispatch).answered(result) if rules
  end

  def pass?(contact)
    return false unless accepts?(contact)
    return true if rules.nil?

    reason = rules.stopped || rules.outside_hours || register(contact)
    raise Hold, reason.to_s if HOLDS.include?(reason)

    reason.nil?
  end

  private

  def register(contact)
    rules.register(contact: contact, proactive: true, origin: 'campaign', campaign_id: campaign.id)
  end

  def accepts?(contact)
    return false if contact.blocked?

    preference = ContactCommunicationPreference.for(contact)
    return false if preference.refuses_marketing?

    !rules&.policy&.require_consent? || preference.marketing_granted?
  end

  def rules
    return @rules if defined?(@rules)

    @rules = Outreach::ChannelRules.applies_to?(campaign.inbox) ? Outreach::ChannelRules.new(campaign.inbox) : nil
  end
end
