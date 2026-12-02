module Tracking
  # Links a WhatsApp conversation back to the tracking link that brought the
  # lead in. The first inbound message carries a `ZFxxxxx` code embedded in the
  # redirect message; matching it fills the contact first-touch origin and
  # records a touchpoint without overwriting an earlier origin.
  class AttributionService
    REF_PATTERN = /\bZF([A-HJ-NP-Z2-9]{5})\b/i
    PAID_MEDIUM_SOURCES = %w[google_ads meta_ads].freeze

    def initialize(contact)
      @contact = contact
      @account = contact.account
    end

    # Returns the matched ref when the text carries a valid tracking code.
    def attribute_from_text(text)
      match = text.to_s.match(REF_PATTERN)
      return if match.blank?

      click = account.tracking_clicks.find_by(ref: "#{TrackingClick::REF_PREFIX}#{match[1]}".upcase)
      return if click.blank?
      return if click.contact_id.present? && click.contact_id != contact.id

      claim_click(click)
      record_touchpoint(click)
      apply_first_touch(click)
      click.ref
    end

    def attribute_manually(source:, medium: nil, campaign: nil)
      source = source.to_s.strip.downcase
      campaign = campaign.to_s.strip
      return if source.blank? && campaign.blank?

      medium = medium.to_s.strip.downcase
      medium = default_medium(source) if medium.blank?
      occurred_at = Time.current

      touchpoint = account.tracking_touchpoints.create!(
        contact: contact, source: source.presence || 'manual', medium: medium, campaign: campaign,
        quality: 'manual', provenance: 'manual', occurred_at: occurred_at
      )
      apply_manual_first_touch(source: source.presence || 'manual', medium: medium, campaign: campaign, occurred_at: occurred_at)
      touchpoint
    end

    private

    attr_reader :contact, :account

    def claim_click(click)
      return if click.contact_id.present?

      click.update!(contact_id: contact.id, attributed_at: Time.current)
    end

    def record_touchpoint(click)
      account.tracking_touchpoints.create!(
        contact: contact,
        tracking_click: click,
        tracking_campaign: click.tracking_campaign,
        source: click.source, medium: click.medium, campaign: click.campaign,
        content: click.content, term: click.term, gclid: click.gclid, fbclid: click.fbclid,
        ref: click.ref,
        quality: confirmed_click_id?(click) ? 'confirmed_id' : 'declared',
        provenance: 'whatsapp_ref',
        occurred_at: click.created_at
      )
    rescue ActiveRecord::RecordNotUnique
      nil
    end

    def apply_first_touch(click)
      update_origin(
        source: click.source, medium: click.medium, campaign: click.campaign,
        content: click.content, term: click.term,
        click_id: click.gclid.presence || click.fbclid, ref: click.ref, at: click.created_at
      )
    end

    def apply_manual_first_touch(source:, medium:, campaign:, occurred_at:)
      update_origin(source: source, medium: medium, campaign: campaign, content: nil, term: nil,
                    click_id: nil, ref: nil, at: occurred_at)
    end

    def update_origin(source:, medium:, campaign:, content:, term:, click_id:, ref:, at:)
      attributes = contact.additional_attributes || {}
      return if attributes['origin_source'].present? || attributes['origin_ref'].present?

      contact.update!(additional_attributes: attributes.merge(
        'origin_source' => source.to_s,
        'origin_medium' => medium.to_s,
        'origin_campaign' => campaign.to_s,
        'origin_content' => content.to_s,
        'origin_term' => term.to_s,
        'origin_click_id' => click_id.to_s,
        'origin_ref' => ref.to_s,
        'origin_at' => at&.iso8601
      ))
    end

    def confirmed_click_id?(click)
      click.gclid.present? || click.fbclid.present?
    end

    def default_medium(source)
      PAID_MEDIUM_SOURCES.include?(source) ? 'cpc' : 'organic'
    end
  end
end
