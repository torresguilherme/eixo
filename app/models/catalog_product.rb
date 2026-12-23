class CatalogProduct < ApplicationRecord
  include CanonicalMoney

  canonical_money :price, :cost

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
  has_many :knowledge_conflicts, class_name: 'AiKnowledgeConflict', dependent: :nullify
  has_many :knowledge_chunks, class_name: 'AiKnowledgeChunk', dependent: :nullify

  enum :product_type, PRODUCT_TYPES, validate: true

  validates :name, presence: true, length: { maximum: 255 }
  validates :unit, presence: true, length: { maximum: 32 }
  validates :price, :cost, numericality: { greater_than_or_equal_to: 0 }
  validates :stock_quantity, :minimum_stock, numericality: { greater_than_or_equal_to: 0 }
  # Case-insensitive uniqueness per account is enforced in the model (AGENTS.md:
  # prefer model-level rules); the (account_id, sku|name) index serves lookups.
  validates :sku, uniqueness: { scope: :account_id, case_sensitive: false }, allow_nil: true # rubocop:disable Rails/UniqueValidationWithoutIndex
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
