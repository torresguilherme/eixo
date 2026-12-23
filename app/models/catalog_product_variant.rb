class CatalogProductVariant < ApplicationRecord
  include CanonicalMoney

  canonical_money :price, :cost

  belongs_to :account
  belongs_to :catalog_product

  has_many :catalog_stock_movements, dependent: :nullify

  validates :name, presence: true, length: { maximum: 255 }
  validates :price, :cost, :stock_quantity, numericality: { greater_than_or_equal_to: 0 }
  # Case-insensitive uniqueness per account is enforced in the model (AGENTS.md:
  # prefer model-level rules); the (account_id, sku|name) index serves lookups.
  validates :sku, uniqueness: { scope: :account_id, case_sensitive: false }, allow_nil: true # rubocop:disable Rails/UniqueValidationWithoutIndex
  validate :account_must_match_product

  before_validation :normalize_sku

  scope :ordered, -> { order(:position, :id) }
  scope :active, -> { where(active: true) }

  private

  def normalize_sku
    self.sku = sku.presence&.strip
  end

  def account_must_match_product
    return if catalog_product.nil? || account_id.nil?
    return if catalog_product.account_id == account_id

    errors.add(:catalog_product, 'must belong to the same account')
  end
end
