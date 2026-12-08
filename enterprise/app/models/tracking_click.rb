# == Schema Information
#
# Table name: tracking_clicks
#
#  id                   :bigint           not null, primary key
#  attributed_at        :datetime
#  campaign             :string
#  content              :string
#  fbclid               :string
#  gclid                :string
#  landing              :string
#  medium               :string
#  ref                  :string           not null
#  referrer             :string
#  source               :string
#  term                 :string
#  user_agent           :string
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :bigint           not null
#  contact_id           :bigint
#  tracking_campaign_id :bigint
#  tracking_link_id     :bigint
#
# Indexes
#
#  index_tracking_clicks_on_account_id                 (account_id)
#  index_tracking_clicks_on_account_id_and_contact_id  (account_id,contact_id)
#  index_tracking_clicks_on_account_id_and_created_at  (account_id,created_at)
#  index_tracking_clicks_on_contact_id                 (contact_id)
#  index_tracking_clicks_on_ref                        (ref) UNIQUE
#  index_tracking_clicks_on_tracking_campaign_id       (tracking_campaign_id)
#  index_tracking_clicks_on_tracking_link_id           (tracking_link_id)
#
# Foreign Keys
#
#  fk_rails_...  (tracking_campaign_id => tracking_campaigns.id)
#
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
