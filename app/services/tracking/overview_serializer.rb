# Plain field mapping of tracking campaigns and links for the acquisition
# overview; the metrics themselves are computed by Tracking::Overview.
module Tracking::OverviewSerializer
  module_function

  def campaign(campaign)
    {
      id: campaign.id,
      name: campaign.name,
      provider: campaign.provider,
      status: campaign.status,
      objective: campaign.objective,
      channel: campaign.channel,
      source: campaign.utm_source,
      medium: campaign.utm_medium,
      campaign: campaign.utm_campaign,
      budget: campaign.budget.to_f,
      spend: campaign.spend.to_f,
      currency: campaign.currency
    }
  end

  def link(link, leads:)
    {
      id: link.id,
      name: link.name,
      slug: link.slug,
      redirect_path: link.redirect_path,
      channel: link.channel,
      source: link.source,
      medium: link.medium,
      campaign: link.campaign,
      investment: link.investment.to_f,
      active: link.active,
      clicks: link.tracking_clicks_count,
      leads: leads
    }
  end
end
