require 'rails_helper'

RSpec.describe CatalogProductVariant, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:catalog_product) }
    it { is_expected.to have_many(:catalog_stock_movements).dependent(:nullify) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }

    it 'rejects a variant whose account does not match the product' do
      product = create(:catalog_product)
      variant = build(:catalog_product_variant, catalog_product: product, account: create(:account))

      expect(variant).not_to be_valid
      expect(variant.errors[:catalog_product]).to be_present
    end

    it 'rejects a duplicate sku within the account' do
      existing = create(:catalog_product_variant)

      expect(build(:catalog_product_variant, catalog_product: existing.catalog_product, sku: existing.sku)).not_to be_valid
    end

    it 'strips surrounding space from the sku' do
      variant = create(:catalog_product_variant, sku: '  VAR-9  ')

      expect(variant.sku).to eq('VAR-9')
    end
  end
end
