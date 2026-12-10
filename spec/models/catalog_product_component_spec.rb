require 'rails_helper'

RSpec.describe CatalogProductComponent, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:parent_product).class_name('CatalogProduct') }
    it { is_expected.to belong_to(:component_product).class_name('CatalogProduct') }
  end

  describe 'validations' do
    it 'requires a positive quantity' do
      component = build(:catalog_product_component, quantity: 0)

      expect(component).not_to be_valid
      expect(component.errors[:quantity]).to be_present
    end

    it 'rejects the same component twice in one kit' do
      component = create(:catalog_product_component)

      duplicate = build(:catalog_product_component, account: component.account,
                                                    parent_product: component.parent_product,
                                                    component_product: component.component_product)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:component_product_id]).to be_present
    end

    it 'rejects a component equal to the parent product' do
      product = create(:catalog_product)

      component = build(:catalog_product_component, account: product.account,
                                                    parent_product: product, component_product: product)

      expect(component).not_to be_valid
      expect(component.errors[:component_product]).to be_present
    end
  end
end
