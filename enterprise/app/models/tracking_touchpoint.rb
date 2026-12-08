# == Schema Information
#
# Table name: tracking_touchpoints
#
#  id                   :bigint           not null, primary key
#  campaign             :string
#  content              :string
#  fbclid               :string
#  gclid                :string
#  medium               :string
#  occurred_at          :datetime         not null
#  provenance           :string           default("whatsapp_ref"), not null
#  quality              :string           default("declared"), not null
#  ref                  :string
#  source               :string
#  term                 :string
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :bigint           not null
#  contact_id           :bigint           not null
#  tracking_campaign_id :bigint
#  tracking_click_id    :bigint
#
# Indexes
#
#  index_tracking_touchpoints_on_account_id                  (account_id)
#  index_tracking_touchpoints_on_account_id_and_contact_id   (account_id,contact_id)
#  index_tracking_touchpoints_on_account_id_and_occurred_at  (account_id,occurred_at)
#  index_tracking_touchpoints_on_contact_id                  (contact_id)
#  index_tracking_touchpoints_on_tracking_campaign_id        (tracking_campaign_id)
#  index_tracking_touchpoints_on_tracking_click_id           (tracking_click_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (tracking_campaign_id => tracking_campaigns.id)
#  fk_rails_...  (tracking_click_id => tracking_clicks.id)
#
class TrackingTouchpoint < ApplicationRecord
  belongs_to :account
  belongs_to :contact
  belongs_to :tracking_click, optional: true
  belongs_to :tracking_campaign, optional: true

  validates :occurred_at, presence: true

  scope :since, ->(time) { where(occurred_at: time..) }
  scope :ordered, -> { order(occurred_at: :desc) }

  def channel
    Tracking::Channel.classify(source: source, medium: medium, gclid: gclid, fbclid: fbclid)
  end
end
