class TrackingLink < ApplicationRecord
  include CanonicalMoney

  canonical_money :investment

  RESERVED_SLUGS = %w[site].freeze
  MAX_SLUG_ATTEMPTS = 3

  belongs_to :account
  belongs_to :tracking_campaign, optional: true
  has_many :tracking_clicks, dependent: :destroy_async

  validates :name, presence: true, length: { maximum: 160 }
  validates :name, uniqueness: { scope: :account_id, case_sensitive: false }
  validates :slug, presence: true, uniqueness: true, length: { maximum: 60 },
                   format: { with: /\A[a-z0-9][a-z0-9-]*\z/ }
  validates :investment, numericality: { greater_than_or_equal_to: 0 }
  validate :campaign_must_belong_to_account

  before_validation :assign_slug, if: -> { slug.blank? && name.present? }

  scope :ordered, -> { order(created_at: :desc) }
  scope :active, -> { where(active: true) }

  # Two concurrent requests can derive the same slug before either is
  # committed, which then trips the unique index instead of the validation.
  # Regenerate the slug and retry rather than failing the request. An explicit
  # slug is never rewritten, so a real conflict still surfaces as a validation
  # error.
  def self.create_with_unique_slug!(attributes)
    attributes = attributes.with_indifferent_access
    attempts = 0

    begin
      create!(attributes)
    rescue ActiveRecord::RecordNotUnique
      attempts += 1
      raise if attributes[:slug].present? || attempts >= MAX_SLUG_ATTEMPTS

      retry
    end
  end

  def channel
    Tracking::Channel.classify(source: source, medium: medium)
  end

  def redirect_path
    "/r/#{slug}"
  end

  private

  def assign_slug
    base = name.to_s.parameterize.first(40).presence || 'link'
    base = 'link' if RESERVED_SLUGS.include?(base)
    candidate = base
    suffix = 1

    while self.class.exists?(slug: candidate)
      suffix += 1
      candidate = "#{base}-#{suffix}"
    end

    self.slug = candidate
  end

  def campaign_must_belong_to_account
    return if tracking_campaign.nil? || account_id.nil? || tracking_campaign.account_id == account_id

    errors.add(:tracking_campaign, 'must belong to the same account')
  end
end
