# == Schema Information
#
# Table name: catalog_product_variants
#
#  id                 :bigint           not null, primary key
#  active             :boolean          default(TRUE), not null
#  cost               :decimal(14, 2)   default(0.0), not null
#  name               :string           not null
#  position           :integer          default(0), not null
#  price              :decimal(14, 2)   default(0.0), not null
#  sku                :string
#  stock_quantity     :decimal(14, 3)   default(0.0), not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_id         :bigint           not null
#  catalog_product_id :bigint           not null
#
# Indexes
#
#  idx_on_catalog_product_id_position_e3447a913d         (catalog_product_id,position)
#  index_catalog_product_variants_on_account_id          (account_id)
#  index_catalog_product_variants_on_account_id_and_sku  (account_id,sku)
#  index_catalog_product_variants_on_catalog_product_id  (catalog_product_id)
#
class CatalogProductVariant < ApplicationRecord
  belongs_to :account
  belongs_to :catalog_product

  has_many :catalog_stock_movements, dependent: :nullify

  validates :name, presence: true, length: { maximum: 255 }
  validates :price, :cost, :stock_quantity, numericality: { greater_than_or_equal_to: 0 }
  validates :sku, uniqueness: { scope: :account_id, case_sensitive: false }, allow_nil: true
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
