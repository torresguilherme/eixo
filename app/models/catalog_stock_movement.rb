class CatalogStockMovement < ApplicationRecord
  include CanonicalMoney

  canonical_money :unit_cost

  MOVEMENT_TYPES = { entry: 0, exit: 1, adjustment: 2 }.freeze

  belongs_to :account
  belongs_to :catalog_product
  belongs_to :catalog_product_variant, optional: true
  belongs_to :user, optional: true

  enum :movement_type, MOVEMENT_TYPES, validate: true

  validates :quantity, numericality: { greater_than: 0 }
  validates :unit_cost, numericality: { greater_than_or_equal_to: 0 }
  validate :associations_must_belong_to_account
  validate :variant_must_belong_to_product
  validate :enough_stock_available

  before_validation :default_occurred_at

  scope :recent, -> { order(occurred_at: :desc, id: :desc) }

  private

  def default_occurred_at
    self.occurred_at ||= Time.current
  end

  def associations_must_belong_to_account
    return if account_id.nil?

    errors.add(:catalog_product, 'must belong to the same account') if catalog_product && catalog_product.account_id != account_id
    errors.add(:user, 'must belong to the same account') if user && !account.users.exists?(id: user.id)
  end

  def variant_must_belong_to_product
    return if catalog_product_variant.nil? || catalog_product_id.nil?
    return if catalog_product_variant.catalog_product_id == catalog_product_id

    errors.add(:catalog_product_variant, 'must belong to the product')
  end

  # An exit can never take more than what is currently in stock. Entry and
  # adjustment are unconstrained because they increase the balance.
  def enough_stock_available
    return unless exit?
    return if quantity.blank? || catalog_product.blank?

    target = catalog_product_variant || catalog_product
    errors.add(:quantity, 'exceeds available stock') if quantity > target.stock_quantity
  end
end
