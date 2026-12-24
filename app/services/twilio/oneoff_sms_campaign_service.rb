class Twilio::OneoffSmsCampaignService
  pattr_initialize [:campaign!]

  def perform
    raise "Invalid campaign #{campaign.id}" if campaign.inbox.inbox_type != 'Twilio SMS' || !campaign.one_off?
    raise 'Completed Campaign' if campaign.completed?

    audience_label_ids = campaign.audience.select { |audience| audience['type'] == 'Label' }.pluck('id')
    audience_labels = campaign.account.labels.where(id: audience_label_ids).pluck(:title)
    process_audience(audience_labels)
    campaign.completed!
  end

  private

  delegate :inbox, to: :campaign
  delegate :channel, to: :inbox

  def gate
    @gate ||= Outreach::CampaignGate.new(campaign: campaign)
  end

  def process_audience(audience_labels)
    campaign.account.contacts.tagged_with(audience_labels, any: true).each do |contact|
      next if contact.phone_number.blank?

      gate.deliver(contact) { send_to(contact) }
    end
  end

  def send_to(contact)
    content = Liquid::CampaignTemplateService.new(campaign: campaign, contact: contact).call(campaign.message)
    channel.send_message(to: contact.phone_number, body: content).try(:sid)
  rescue Twilio::REST::TwilioError => e
    Rails.logger.error("[Twilio Campaign #{campaign.id}] Failed to send to contact #{contact.id}: #{e.message}")
    Outreach::FailureKind.from_exception(e)
  end
end
