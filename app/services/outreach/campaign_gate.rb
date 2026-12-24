# Campaigns send straight to the provider, without a message record, so they have their own door
# with the same rules. A refusal skips the contact; a stopped channel holds the whole campaign.
class Outreach::CampaignGate
  class Hold < StandardError; end

  HOLDS = %i[paused disconnected outside_hours daily_limit new_contact_limit].freeze

  pattr_initialize [:campaign!]

  def pass?(contact)
    return false unless accepts?(contact)
    return true if rules.nil?

    reason = rules.stopped || rules.outside_hours || rules.register(contact: contact, proactive: true, campaign_id: campaign.id)
    raise Hold, reason.to_s if HOLDS.include?(reason)

    reason.nil?
  end

  private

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
