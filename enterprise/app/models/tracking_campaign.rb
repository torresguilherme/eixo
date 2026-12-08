# == Schema Information
#
# Table name: tracking_campaigns
#
#  id           :bigint           not null, primary key
#  budget       :decimal(14, 2)   default(0.0), not null
#  currency     :string           default("BRL"), not null
#  data_source  :string           default("manual"), not null
#  end_date     :date
#  is_paid      :boolean          default(FALSE), not null
#  name         :string           not null
#  objective    :string           default("leads"), not null
#  provider     :string           default("manual"), not null
#  spend        :decimal(14, 2)   default(0.0), not null
#  start_date   :date
#  status       :string           default("active"), not null
#  utm_campaign :string
#  utm_medium   :string
#  utm_source   :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  account_id   :bigint           not null
#  external_id  :string
#
# Indexes
#
#  index_tracking_campaigns_on_account_id           (account_id)
#  index_tracking_campaigns_on_account_id_and_name  (account_id,name) UNIQUE
#
class TrackingCampaign < ApplicationRecord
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
