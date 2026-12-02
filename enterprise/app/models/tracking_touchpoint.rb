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
