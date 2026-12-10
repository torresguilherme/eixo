class TrackingClick < ApplicationRecord
  REF_PREFIX = 'ZF'.freeze
  REF_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'.freeze
  REF_LENGTH = 5

  belongs_to :account
  belongs_to :tracking_link, optional: true, counter_cache: :tracking_clicks_count
  belongs_to :tracking_campaign, optional: true
  belongs_to :contact, optional: true
  has_many :tracking_touchpoints, dependent: :nullify

  validates :ref, presence: true, uniqueness: true

  scope :since, ->(time) { where(created_at: time..) }

  # Short public code printed on the WhatsApp message and matched back to the
  # contact on the first inbound message. Unique across the whole installation
  # because the public redirect resolves links by ref without an account.
  def self.generate_ref
    loop do
      candidate = REF_PREFIX + Array.new(REF_LENGTH) { REF_ALPHABET[SecureRandom.random_number(REF_ALPHABET.length)] }.join
      return candidate unless exists?(ref: candidate)
    end
  end

  def channel
    Tracking::Channel.classify(source: source, medium: medium, gclid: gclid, fbclid: fbclid)
  end
end
