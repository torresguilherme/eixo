require 'rails_helper'

RSpec.describe CatalogStockMovement, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to belong_to(:catalog_product) }
    it { is_expected.to belong_to(:catalog_product_variant).optional }
    it { is_expected.to belong_to(:user).optional }
  end

  describe 'enums' do
    it { is_expected.to define_enum_for(:movement_type).with_values(entry: 0, exit: 1, adjustment: 2) }
  end

  describe 'validations' do
    it 'requires a positive quantity' do
      expect(build(:catalog_stock_movement, quantity: 0)).not_to be_valid
    end

    it 'defaults occurred_at to now' do
      movement = build(:catalog_stock_movement, occurred_at: nil)

      expect(movement).to be_valid
      expect(movement.occurred_at).to be_present
    end

    it 'rejects an exit larger than the available stock' do
      product = create(:catalog_product, stock_quantity: 3)

      movement = build(:catalog_stock_movement, :exit, catalog_product: product, quantity: 4)

      expect(movement).not_to be_valid
      expect(movement.errors[:quantity]).to be_present
    end

    it 'accepts an exit within the available stock' do
      product = create(:catalog_product, stock_quantity: 3)

      expect(build(:catalog_stock_movement, :exit, catalog_product: product, quantity: 2)).to be_valid
    end

    it 'checks stock on the variant when one is given' do
      product = create(:catalog_product, stock_quantity: 100)
      variant = create(:catalog_product_variant, catalog_product: product, stock_quantity: 1)

      movement = build(:catalog_stock_movement, :exit, catalog_product: product,
                                                       catalog_product_variant: variant, quantity: 2)

      expect(movement).not_to be_valid
    end

    it 'rejects a variant that belongs to another product' do
      product = create(:catalog_product)
      other_variant = create(:catalog_product_variant)

      movement = build(:catalog_stock_movement, catalog_product: product, catalog_product_variant: other_variant)

      expect(movement).not_to be_valid
      expect(movement.errors[:catalog_product_variant]).to be_present
    end
  end

  describe 'recent scope' do
    it 'orders by occurred_at then id descending' do
      product = create(:catalog_product)
      older = create(:catalog_stock_movement, catalog_product: product, occurred_at: 2.days.ago)
      newer = create(:catalog_stock_movement, catalog_product: product, occurred_at: 1.day.ago)

      expect(product.catalog_stock_movements.recent.pluck(:id)).to eq([newer.id, older.id])
    end
  end
end
