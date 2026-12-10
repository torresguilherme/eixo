require 'rails_helper'

RSpec.describe CatalogSupplier, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to have_many(:catalog_products).dependent(:nullify) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_length_of(:name).is_at_most(255) }

    it 'rejects a duplicate name within the same account' do
      existing = create(:catalog_supplier)

      duplicate = build(:catalog_supplier, account: existing.account, name: existing.name)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:name]).to be_present
    end

    it 'allows the same name across accounts' do
      existing = create(:catalog_supplier)

      expect(build(:catalog_supplier, name: existing.name)).to be_valid
    end
  end

  describe 'destruction' do
    it 'nullifies the supplier on associated products' do
      supplier = create(:catalog_supplier)
      product = create(:catalog_product, account: supplier.account, catalog_supplier: supplier)

      supplier.destroy!

      expect(product.reload.catalog_supplier_id).to be_nil
    end
  end
end
