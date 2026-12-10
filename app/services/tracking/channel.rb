# Maps a raw UTM/click-id combination to a readable acquisition channel.
# Google/Meta paid traffic is detected from the click id even when the UTMs
# are missing, which is what the overview groups by.
class Tracking::Channel
  PAID_MEDIUM = /\A(cpc|ppc|paid|ads|pago|cpm|display)\z/i
  META_SOURCES = %w[facebook meta instagram fb ig].freeze
  GOOGLE_SOURCES = %w[google googleads adwords].freeze

  # Checked in order: the first matching rule names the channel.
  CHANNEL_RULES = [
    %w[google_ads google_ads?],
    %w[google_organic google?],
    %w[meta_ads meta_ads?],
    %w[instagram instagram?],
    %w[facebook facebook?],
    %w[tiktok tiktok?],
    %w[youtube youtube?],
    %w[referral referral?],
    %w[email email?],
    %w[site site?],
    %w[other source?]
  ].freeze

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
    rule = CHANNEL_RULES.find { |_channel, predicate| send(predicate) }
    rule ? rule.first : 'direct'
  end

  private

  def google_ads?
    @gclid.present? || (google? && paid?)
  end

  def meta_ads?
    @fbclid.present? || (meta? && paid?)
  end

  def instagram?
    @source.include?('instagram') || @source == 'ig'
  end

  def facebook?
    @source.include?('facebook') || @source == 'fb'
  end

  def tiktok?
    @source.include?('tiktok')
  end

  def youtube?
    @source.include?('youtube')
  end

  def referral?
    @source.match?(/indica|referral|parceir/) || @medium == 'referral'
  end

  def email?
    @source.include?('email') || @medium == 'email'
  end

  def site?
    @source.include?('site') || @medium == 'site'
  end

  def source?
    @source.present?
  end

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
