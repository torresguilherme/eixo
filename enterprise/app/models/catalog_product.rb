# == Schema Information
#
# Table name: catalog_products
#
#  id                  :bigint           not null, primary key
#  active              :boolean          default(TRUE), not null
#  cost                :decimal(14, 2)   default(0.0), not null
#  description         :text
#  minimum_stock       :decimal(14, 3)   default(0.0), not null
#  name                :string           not null
#  price               :decimal(14, 2)   default(0.0), not null
#  product_type        :integer          default("product"), not null
#  sku                 :string
#  stock_quantity      :decimal(14, 3)   default(0.0), not null
#  track_inventory     :boolean          default(TRUE), not null
#  unit                :string           default("unit"), not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  account_id          :bigint           not null
#  catalog_category_id :bigint
#  catalog_supplier_id :bigint
#
# Indexes
#
#  index_catalog_products_on_account_id                   (account_id)
#  index_catalog_products_on_account_id_and_active        (account_id,active)
#  index_catalog_products_on_account_id_and_name          (account_id,name)
#  index_catalog_products_on_account_id_and_product_type  (account_id,product_type)
#  index_catalog_products_on_account_id_and_sku           (account_id,sku)
#  index_catalog_products_on_catalog_category_id          (catalog_category_id)
#  index_catalog_products_on_catalog_supplier_id          (catalog_supplier_id)
#
class CatalogProduct < ApplicationRecord
  PRODUCT_TYPES = { product: 0, service: 1, digital: 2, input: 3, kit: 4 }.freeze

  belongs_to :account
  belongs_to :catalog_category, optional: true, counter_cache: true
  belongs_to :catalog_supplier, optional: true, counter_cache: true

  has_many :catalog_product_variants, dependent: :destroy_async
  has_many :catalog_stock_movements, dependent: :destroy_async
  has_many :components, class_name: 'CatalogProductComponent', foreign_key: :parent_product_id,
                        dependent: :destroy_async, inverse_of: :parent_product
  # Rows where this product is an ingredient of a kit; removed when the product
  # is deleted so no composition line points at a missing product.
  has_many :kit_usages, class_name: 'CatalogProductComponent', foreign_key: :component_product_id,
                        dependent: :destroy_async, inverse_of: :component_product
  has_many :component_products, through: :components, source: :component_product

  enum :product_type, PRODUCT_TYPES, validate: true

  validates :name, presence: true, length: { maximum: 255 }
  validates :unit, presence: true, length: { maximum: 32 }
  validates :price, :cost, numericality: { greater_than_or_equal_to: 0 }
  validates :stock_quantity, :minimum_stock, numericality: { greater_than_or_equal_to: 0 }
  validates :sku, uniqueness: { scope: :account_id, case_sensitive: false }, allow_nil: true
  validate :associations_must_belong_to_account

  before_validation :normalize_sku

  scope :ordered, -> { order(:name) }

  def low_stock?
    track_inventory? && stock_quantity <= minimum_stock
  end

  # Stock for a kit is derived from its component products rather than tracked on
  # the kit itself, so the available quantity is the smallest number of complete
  # kits each component allows.
  def available_stock
    return stock_quantity.to_f unless kit? && components.exists?

    components.includes(:component_product).filter_map do |component|
      product = component.component_product
      next if product.nil? || !component.quantity.positive?

      product.stock_quantity / component.quantity
    end.min.to_f.floor
  end

  private

  def normalize_sku
    self.sku = sku.presence&.strip
  end

  def associations_must_belong_to_account
    [catalog_category, catalog_supplier].each do |record|
      next if record.nil? || account_id.nil? || record.account_id == account_id

      errors.add(:base, "#{record.class.model_name.human} must belong to the same account")
    end
  end
end
