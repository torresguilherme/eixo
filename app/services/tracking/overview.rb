# Builds the acquisition overview: how many clicks the links received, how
# many of them turned into attributed contacts (leads) and how much revenue
# those leads produced, grouped by channel and campaign.
class Tracking::Overview
  DEFAULT_WINDOW_DAYS = 30
  MIN_WINDOW_DAYS = 7
  MAX_WINDOW_DAYS = 180

  ClickRow = Struct.new(:source, :medium, :gclid, :fbclid, :created_at, :tracking_campaign_id, :contact_id)

  def self.window_days(value)
    days = value.to_i
    days = DEFAULT_WINDOW_DAYS if days <= 0
    days.clamp(MIN_WINDOW_DAYS, MAX_WINDOW_DAYS)
  end

  def initialize(account, days: DEFAULT_WINDOW_DAYS)
    @account = account
    @days = self.class.window_days(days)
    @since = (@days - 1).days.ago.beginning_of_day
  end

  def as_json
    {
      window_days: days,
      since: since.iso8601,
      totals: totals,
      series: series,
      channels: channels,
      campaigns: campaigns,
      links: links
    }
  end

  private

  attr_reader :account, :days, :since

  def click_rows
    @click_rows ||= account.tracking_clicks.since(since).pluck(*ClickRow.members).map { |values| ClickRow.new(*values) }
  end

  def clicks_by_campaign
    @clicks_by_campaign ||= click_rows.group_by(&:tracking_campaign_id)
  end

  def attributed_touchpoints_by_campaign
    @attributed_touchpoints_by_campaign ||= attributed_touchpoints.group_by(&:tracking_campaign_id)
  end

  # First touchpoint of every attributed contact, resolved with a single
  # grouped query so the overview does not walk the whole touchpoint table.
  def first_touchpoints
    @first_touchpoints ||= begin
      first_ids = account.tracking_touchpoints.group(:contact_id).minimum(:id).values
      account.tracking_touchpoints.where(id: first_ids).to_a
    end
  end

  def attributed_touchpoints
    @attributed_touchpoints ||= first_touchpoints.select { |touchpoint| touchpoint.occurred_at >= since }
  end

  def attributed_contact_ids
    @attributed_contact_ids ||= attributed_touchpoints.map(&:contact_id)
  end

  def won_deals_by_contact
    @won_deals_by_contact ||= Deal
                              .where(account_id: account.id, contact_id: attributed_contact_ids, status: :won)
                              .group(:contact_id)
                              .sum(:value)
  end

  def won_contact_ids
    @won_contact_ids ||= won_deals_by_contact.keys.to_set
  end

  def won?(contact_id)
    won_contact_ids.include?(contact_id)
  end

  def revenue_of(contact_ids)
    contact_ids.sum { |contact_id| revenue_for(contact_id) }.to_f
  end

  def revenue_for(contact_id)
    won_deals_by_contact[contact_id].to_f
  end

  def link_investment_by_campaign
    @link_investment_by_campaign ||= account.tracking_links.group(:tracking_campaign_id).sum(:investment)
  end

  def link_leads_by_link
    @link_leads_by_link ||= account.tracking_clicks
                                   .where.not(contact_id: nil)
                                   .group(:tracking_link_id)
                                   .distinct
                                   .count(:contact_id)
  end

  def totals
    converted_ids = attributed_contact_ids.select { |contact_id| won?(contact_id) }

    {
      clicks: click_rows.size,
      leads: attributed_contact_ids.size,
      sales: converted_ids.size,
      revenue: revenue_of(converted_ids),
      investment: investment_total
    }.merge(coverage_totals)
  end

  def coverage_totals
    contacts_count = account.contacts.count

    {
      contacts: contacts_count,
      attributed_contacts: first_touchpoints.size,
      unattributed: [contacts_count - first_touchpoints.size, 0].max,
      with_click_id: attributed_touchpoints.count { |touchpoint| touchpoint.gclid.present? || touchpoint.fbclid.present? }
    }
  end

  def investment_total
    (account.tracking_links.sum(:investment) + account.tracking_campaigns.sum(:spend)).to_f
  end

  # One row per day of the window, oldest first.
  def series
    rows_by_date = (0...days).to_h do |offset|
      date = since.to_date + offset
      [date, { date: date.iso8601, clicks: 0, leads: 0, sales: 0 }]
    end

    count_clicks_by_day(rows_by_date)
    count_leads_by_day(rows_by_date)
    rows_by_date.values
  end

  def count_clicks_by_day(rows_by_date)
    click_rows.each do |row|
      entry = rows_by_date[row.created_at.to_date]
      entry[:clicks] += 1 if entry
    end
  end

  def count_leads_by_day(rows_by_date)
    attributed_touchpoints.each do |touchpoint|
      entry = rows_by_date[touchpoint.occurred_at.to_date]
      next if entry.nil?

      entry[:leads] += 1
      entry[:sales] += 1 if won?(touchpoint.contact_id)
    end
  end

  def channels
    stats = Hash.new { |hash, key| hash[key] = { channel: key, clicks: 0, leads: 0, sales: 0, revenue: 0 } }

    click_rows.each { |row| stats[click_channel(row)][:clicks] += 1 }
    attributed_touchpoints.each { |touchpoint| add_lead(stats[touchpoint.channel], touchpoint.contact_id) }

    stats.values.sort_by { |entry| [-entry[:leads], -entry[:clicks]] }
  end

  def click_channel(row)
    Tracking::Channel.classify(source: row.source, medium: row.medium, gclid: row.gclid, fbclid: row.fbclid)
  end

  def add_lead(entry, contact_id)
    entry[:leads] += 1
    return unless won?(contact_id)

    entry[:sales] += 1
    entry[:revenue] += revenue_for(contact_id)
  end

  def campaigns
    @campaigns ||= account.tracking_campaigns.ordered.map { |campaign| campaign_stats(campaign) }
  end

  def campaign_stats(campaign)
    Tracking::OverviewSerializer.campaign(campaign).merge(campaign_performance(campaign))
  end

  def campaign_performance(campaign)
    lead_ids = attributed_touchpoints_by_campaign.fetch(campaign.id, []).map(&:contact_id).uniq
    converted_ids = lead_ids.select { |contact_id| won?(contact_id) }
    investment = campaign.spend.to_f + link_investment_by_campaign[campaign.id].to_f
    revenue = revenue_of(converted_ids)

    {
      investment: investment,
      clicks: clicks_by_campaign.fetch(campaign.id, []).size,
      leads: lead_ids.size,
      sales: converted_ids.size,
      revenue: revenue,
      roas: investment.positive? ? (revenue / investment).round(2) : nil
    }
  end

  def links
    @links ||= account.tracking_links.ordered.map do |link|
      Tracking::OverviewSerializer.link(link, leads: link_leads_by_link[link.id] || 0)
    end
  end
end
