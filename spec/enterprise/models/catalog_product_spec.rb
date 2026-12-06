require 'rails_helper'

RSpec.describe CatalogProduct, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:catalog_category).optional }
    it { is_expected.to belong_to(:catalog_supplier).optional }
    it { is_expected.to have_many(:catalog_product_variants).dependent(:destroy_async) }
    it { is_expected.to have_many(:catalog_stock_movements).dependent(:destroy_async) }
    it { is_expected.to have_many(:components).dependent(:destroy_async) }
    it { is_expected.to have_many(:component_products).through(:components) }
  end

  describe 'enums' do
    it { is_expected.to define_enum_for(:product_type).with_values(product: 0, service: 1, digital: 2, input: 3, kit: 4) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:unit) }
    it { is_expected.to validate_length_of(:name).is_at_most(255) }

    it 'rejects negative price and cost' do
      expect(build(:catalog_product, price: -1)).not_to be_valid
      expect(build(:catalog_product, cost: -1)).not_to be_valid
    end

    it 'rejects negative stock and minimum stock' do
      expect(build(:catalog_product, stock_quantity: -1)).not_to be_valid
      expect(build(:catalog_product, minimum_stock: -1)).not_to be_valid
    end

    it 'rejects an invalid product type' do
      product = build(:catalog_product)
      product.product_type = 'unknown'

      expect(product).not_to be_valid
    end

    it 'rejects a duplicate sku within the account' do
      existing = create(:catalog_product)

      expect(build(:catalog_product, account: existing.account, sku: existing.sku)).not_to be_valid
    end

    it 'treats a blank sku as nil so many products can skip it' do
      account = create(:account)
      create(:catalog_product, account: account, sku: nil)

      expect(build(:catalog_product, account: account, sku: '   ')).to be_valid
    end

    it 'norms the sku by stripping surrounding space' do
      product = create(:catalog_product, sku: '  ABC-1  ')

      expect(product.sku).to eq('ABC-1')
    end

    it 'rejects a category from another account' do
      product = build(:catalog_product, account: create(:account))
      product.catalog_category = create(:catalog_category)

      expect(product).not_to be_valid
      expect(product.errors[:base]).to be_present
    end

    it 'rejects a supplier from another account' do
      product = build(:catalog_product, account: create(:account))
      product.catalog_supplier = create(:catalog_supplier)

      expect(product).not_to be_valid
    end
  end

  describe '#low_stock?' do
    it 'is true when tracked stock is at or below the minimum' do
      expect(build(:catalog_product, stock_quantity: 1, minimum_stock: 2)).to be_low_stock
      expect(build(:catalog_product, stock_quantity: 2, minimum_stock: 2)).to be_low_stock
    end

    it 'is false when stock is above the minimum' do
      expect(build(:catalog_product, stock_quantity: 5, minimum_stock: 2)).not_to be_low_stock
    end

    it 'is false when inventory is not tracked' do
      expect(build(:catalog_product, track_inventory: false, stock_quantity: 0, minimum_stock: 2)).not_to be_low_stock
    end
  end

  describe '#available_stock' do
    it 'returns the tracked quantity for a simple product' do
      expect(build(:catalog_product, stock_quantity: 7).available_stock).to eq(7)
    end

    it 'derives kit availability from the scarcest component' do
      account = create(:account)
      part_a = create(:catalog_product, account: account, stock_quantity: 10)
      part_b = create(:catalog_product, account: account, stock_quantity: 3)
      kit = create(:catalog_product, :kit, account: account)
      create(:catalog_product_component, account: account, parent_product: kit, component_product: part_a, quantity: 2)
      create(:catalog_product_component, account: account, parent_product: kit, component_product: part_b, quantity: 1)

      expect(kit.available_stock).to eq(3)
    end

    it 'ignores a component whose product was removed' do
      account = create(:account)
      part = create(:catalog_product, account: account, stock_quantity: 10)
      kit = create(:catalog_product, :kit, account: account)
      create(:catalog_product_component, account: account, parent_product: kit, component_product: part, quantity: 1)

      part.delete
      kit.reload

      expect(kit.available_stock).to eq(0)
    end
  end
end
