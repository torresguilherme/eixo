# == Schema Information
#
# Table name: catalog_stock_movements
#
#  id                         :bigint           not null, primary key
#  movement_type              :integer          default("entry"), not null
#  occurred_at                :datetime         not null
#  quantity                   :decimal(14, 3)   default(0.0), not null
#  reason                     :string
#  reference                  :string
#  unit_cost                  :decimal(14, 2)   default(0.0), not null
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  account_id                 :bigint           not null
#  catalog_product_id         :bigint           not null
#  catalog_product_variant_id :bigint
#  user_id                    :bigint
#
# Indexes
#
#  idx_on_account_id_catalog_product_id_26b48f5818                (account_id,catalog_product_id)
#  index_catalog_stock_movements_on_account_id                    (account_id)
#  index_catalog_stock_movements_on_account_id_and_movement_type  (account_id,movement_type)
#  index_catalog_stock_movements_on_account_id_and_occurred_at    (account_id,occurred_at)
#  index_catalog_stock_movements_on_catalog_product_id            (catalog_product_id)
#  index_catalog_stock_movements_on_catalog_product_variant_id    (catalog_product_variant_id)
#  index_catalog_stock_movements_on_user_id                       (user_id)
#
class CatalogStockMovement < ApplicationRecord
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

    if catalog_product && catalog_product.account_id != account_id
      errors.add(:catalog_product, 'must belong to the same account')
    end
    if user && !account.users.exists?(id: user.id)
      errors.add(:user, 'must belong to the same account')
    end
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
