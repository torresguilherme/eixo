class Campaigns::SendWhatsappBatchJob < ApplicationJob
  queue_as :low

  LOCK_TIMEOUT = 15.minutes
  SUSPENSION_GRACE = 3.days
  # A daily limit can spread a campaign over many days before it is given up.
  HOLD_GRACE = 30.days

  def perform(campaign, cursor = 0)
    key = format(Redis::Alfred::WHATSAPP_CAMPAIGN_MUTEX, campaign_id: campaign.id)
    Redis::LockManager.new.with_lock(key, LOCK_TIMEOUT) do
      send_batch(campaign.reload, cursor)
    end
  end

  private

  def send_batch(campaign, cursor)
    return if campaign.completed?
    return wait_for_reactivation(campaign, cursor) if campaign.account.suspended?

    next_cursor = Whatsapp::OneoffCampaignService.new(campaign: campaign).perform_batch(cursor)
    if next_cursor
      self.class.perform_later(campaign, next_cursor)
    else
      complete(campaign)
    end
  rescue Outreach::CampaignGate::Hold => e
    # Contacts already reached are skipped on the next try, so the same cursor is safe.
    Rails.logger.info "[Campaign #{campaign.id}] waiting: #{e.message}"
    wait_for_reactivation(campaign, cursor, grace: HOLD_GRACE)
  end

  # The remaining contacts still get the campaign if the account comes back soon;
  # after that the message is stale and the campaign ends where it stopped.
  def wait_for_reactivation(campaign, cursor, grace: SUSPENSION_GRACE)
    return complete(campaign) if campaign.started_at.nil? || campaign.started_at < grace.ago

    self.class.set(wait: 1.hour).perform_later(campaign, cursor)
  end

  def complete(campaign)
    campaign.with_lock { campaign.completed! unless campaign.completed? }
  end
end
