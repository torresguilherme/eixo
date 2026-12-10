class CatalogProductComponent < ApplicationRecord
  belongs_to :account
  belongs_to :parent_product, class_name: 'CatalogProduct'
  belongs_to :component_product, class_name: 'CatalogProduct'

  validates :quantity, numericality: { greater_than: 0 }
  validates :component_product_id, uniqueness: { scope: :parent_product_id }
  validate :component_must_differ_from_parent
  validate :associations_must_belong_to_account

  private

  def component_must_differ_from_parent
    return if parent_product_id.nil? || parent_product_id != component_product_id

    errors.add(:component_product, 'must be different from the parent product')
  end

  def associations_must_belong_to_account
    return if account_id.nil?

    [parent_product, component_product].each do |record|
      next if record.nil? || record.account_id == account_id

      errors.add(:base, "#{record.class.model_name.human} must belong to the same account")
    end
  end
end
