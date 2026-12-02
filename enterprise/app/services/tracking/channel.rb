module Tracking
  # Maps a raw UTM/click-id combination to a readable acquisition channel.
  # Google/Meta paid traffic is detected from the click id even when the UTMs
  # are missing, which is what the overview groups by.
  class Channel
    PAID_MEDIUM = /\A(cpc|ppc|paid|ads|pago|cpm|display)\z/i
    META_SOURCES = %w[facebook meta instagram fb ig].freeze
    GOOGLE_SOURCES = %w[google googleads adwords].freeze

    def self.classify(source:, medium: nil, gclid: nil, fbclid: nil)
      new(source: source, medium: medium, gclid: gclid, fbclid: fbclid).classify
    end

    def initialize(source:, medium: nil, gclid: nil, fbclid: nil)
      @source = source.to_s.downcase.strip
      @medium = medium.to_s.downcase.strip
      @gclid = gclid.to_s.strip
      @fbclid = fbclid.to_s.strip
    end

    def classify
      return 'google_ads' if @gclid.present? || (google? && paid?)
      return 'google_organic' if google?
      return 'meta_ads' if @fbclid.present? || (meta? && paid?)
      return 'instagram' if @source.include?('instagram') || @source == 'ig'
      return 'facebook' if @source.include?('facebook') || @source == 'fb'
      return 'tiktok' if @source.include?('tiktok')
      return 'youtube' if @source.include?('youtube')
      return 'referral' if @source.match?(/indica|referral|parceir/) || @medium == 'referral'
      return 'email' if @source.include?('email') || @medium == 'email'
      return 'site' if @source == 'site' || @source.include?('site') || @medium == 'site'
      return 'other' if @source.present?

      'direct'
    end

    private

    def paid?
      @medium.match?(PAID_MEDIUM) || @medium.include?('paid')
    end

    def google?
      GOOGLE_SOURCES.any? { |needle| @source.include?(needle) }
    end

    def meta?
      META_SOURCES.include?(@source)
    end
  end
end
