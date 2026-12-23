class TrackingCampaign < ApplicationRecord
  include CanonicalMoney

  canonical_money :budget, :spend

  PROVIDERS = %w[google_ads meta_ads tiktok_ads microsoft_ads ga4 other_paid manual organic].freeze
  OBJECTIVES = %w[leads sales whatsapp branding].freeze
  STATUSES = %w[active paused ended].freeze
  DATA_SOURCES = %w[manual import api_sync].freeze

  belongs_to :account
  has_many :tracking_links, dependent: :nullify
  has_many :tracking_clicks, dependent: :nullify
  has_many :tracking_touchpoints, dependent: :nullify

  validates :name, presence: true, length: { maximum: 160 }
  validates :name, uniqueness: { scope: :account_id, case_sensitive: false }
  validates :provider, inclusion: { in: PROVIDERS }
  validates :objective, inclusion: { in: OBJECTIVES }
  validates :status, inclusion: { in: STATUSES }
  validates :data_source, inclusion: { in: DATA_SOURCES }
  validates :budget, :spend, numericality: { greater_than_or_equal_to: 0 }
  validates :currency, format: { with: /\A[A-Z]{3}\z/ }

  scope :ordered, -> { order(created_at: :desc) }

  def channel
    Tracking::Channel.classify(source: utm_source.presence || provider, medium: utm_medium)
  end
end
