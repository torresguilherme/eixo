module Tracking
  # Builds the acquisition overview: how many clicks the links received, how
  # many of them turned into attributed contacts (leads) and how much revenue
  # those leads produced, grouped by channel and campaign.
  class Overview
    DEFAULT_WINDOW_DAYS = 30
    MIN_WINDOW_DAYS = 7
    MAX_WINDOW_DAYS = 180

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
      @click_rows ||= account.tracking_clicks
                            .since(since)
                            .pluck(:source, :medium, :gclid, :fbclid, :created_at, :tracking_campaign_id, :contact_id)
                            .map do |source, medium, gclid, fbclid, created_at, campaign_id, contact_id|
        { source: source, medium: medium, gclid: gclid, fbclid: fbclid, created_at: created_at,
          tracking_campaign_id: campaign_id, contact_id: contact_id }
      end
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
      @won_contact_ids ||= won_deals_by_contact.keys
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
      converted_ids = attributed_contact_ids & won_contact_ids

      {
        clicks: click_rows.size,
        leads: attributed_contact_ids.size,
        sales: converted_ids.size,
        revenue: converted_ids.sum { |contact_id| revenue_for(contact_id) }.to_f,
        investment: investment_total,
        contacts: account.contacts.count,
        attributed_contacts: first_touchpoints.size,
        unattributed: [account.contacts.count - first_touchpoints.size, 0].max,
        with_click_id: attributed_touchpoints.count { |touchpoint| touchpoint.gclid.present? || touchpoint.fbclid.present? }
      }
    end

    def investment_total
      (account.tracking_links.sum(:investment) + account.tracking_campaigns.sum(:spend)).to_f
    end

    def series
      buckets = (0...days).map { |offset| since.to_date + offset }
      index = buckets.each_with_index.to_h
      rows = buckets.map { |date| { date: date.iso8601, clicks: 0, leads: 0, sales: 0 } }

      click_rows.each do |row|
        position = index[row[:created_at].to_date]
        rows[position][:clicks] += 1 if position
      end

      attributed_touchpoints.each do |touchpoint|
        position = index[touchpoint.occurred_at.to_date]
        next if position.nil?

        rows[position][:leads] += 1
        rows[position][:sales] += 1 if won_contact_ids.include?(touchpoint.contact_id)
      end

      rows
    end

    def channels
      stats = Hash.new { |hash, key| hash[key] = { channel: key, clicks: 0, leads: 0, sales: 0, revenue: 0 } }

      click_rows.each do |row|
        channel = Tracking::Channel.classify(source: row[:source], medium: row[:medium], gclid: row[:gclid], fbclid: row[:fbclid])
        stats[channel][:clicks] += 1
      end

      attributed_touchpoints.each do |touchpoint|
        entry = stats[touchpoint.channel]
        entry[:leads] += 1
        next unless won_contact_ids.include?(touchpoint.contact_id)

        entry[:sales] += 1
        entry[:revenue] += revenue_for(touchpoint.contact_id)
      end

      stats.values.sort_by { |entry| [-entry[:leads], -entry[:clicks]] }
    end

    def campaigns
      @campaigns ||= account.tracking_campaigns.ordered.map { |campaign| campaign_stats(campaign) }
    end

    def campaign_stats(campaign)
      own_touchpoints = attributed_touchpoints.select { |touchpoint| touchpoint.tracking_campaign_id == campaign.id }
      converted_ids = own_touchpoints.map(&:contact_id).uniq & won_contact_ids
      investment = campaign.spend.to_f + link_investment_by_campaign[campaign.id].to_f
      revenue = converted_ids.sum { |contact_id| revenue_for(contact_id) }.to_f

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
        currency: campaign.currency,
        investment: investment,
        clicks: click_rows.count { |row| row[:tracking_campaign_id] == campaign.id },
        leads: own_touchpoints.map(&:contact_id).uniq.size,
        sales: converted_ids.size,
        revenue: revenue,
        roas: investment.positive? ? (revenue / investment).round(2) : nil
      }
    end

    def links
      @links ||= account.tracking_links.ordered.map do |link|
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
          leads: link_leads_by_link[link.id] || 0
        }
      end
    end
  end
end
