require 'rails_helper'

RSpec.describe CatalogCategory, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to have_many(:catalog_products).dependent(:nullify) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_length_of(:name).is_at_most(255) }

    it 'rejects a duplicate name within the same account' do
      existing = create(:catalog_category)

      duplicate = build(:catalog_category, account: existing.account, name: existing.name.upcase)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:name]).to be_present
    end

    it 'allows the same name across accounts' do
      existing = create(:catalog_category)

      expect(build(:catalog_category, name: existing.name)).to be_valid
    end
  end

  describe 'ordered scope' do
    it 'orders by position then name' do
      account = create(:account)
      later = create(:catalog_category, account: account, name: 'B', position: 2)
      earlier = create(:catalog_category, account: account, name: 'A', position: 1)

      expect(account.catalog_categories.ordered.pluck(:id)).to eq([earlier.id, later.id])
    end
  end

  describe 'destruction' do
    it 'nullifies the category on associated products' do
      category = create(:catalog_category)
      product = create(:catalog_product, account: category.account, catalog_category: category)

      category.destroy!

      expect(product.reload.catalog_category_id).to be_nil
    end
  end
end
