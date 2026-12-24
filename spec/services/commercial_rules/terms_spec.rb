require 'rails_helper'

RSpec.describe CommercialRules::Terms do
  let(:account) { create(:account) }
  let(:product) { create(:catalog_product, account: account) }
  let(:scope) { { products: [product.id] } }

  def codes(kind, **terms)
    described_class.new(account, kind, terms).tap(&:valid?).errors.map { |error| [error[:field], error[:code]] }
  end

  it 'refuses a limit without saying whether the value itself counts' do
    base = { percent: '10', combine: 'sum' }

    expect(codes('discount', **base, conditions: [{ field: 'subtotal', value: '300' }])).to eq([['conditions.subtotal', 'choose_comparison']])
    expect(codes('discount', **base, conditions: [{ field: 'subtotal', op: 'gt', value: '300' }])).to be_empty
    expect(codes('freight', rows: [{ places: ['Itu'], amount: '10', free_from: '300' }])).to eq([%w[free_op required]])
  end

  it 'asks whether a fee is always charged instead of assuming' do
    expect(codes('fee', amount: '90', per: 'order')).to eq([%w[required required]])
  end

  it 'sends the usual price of a product to the catalog' do
    expect(codes('price', scope: scope, amount: '50')).to eq([%w[amount use_catalog]])
  end

  it 'refuses products of another account, even beside valid ones' do
    foreign = create(:catalog_product)

    expect(codes('fee', scope: { products: [product.id, foreign.id] }, amount: '9', per: 'order', required: true)).to eq([%w[scope unknown_product]])
  end

  it 'refuses ranges over each other and ambiguous money' do
    expect(codes('price', scope: scope, tiers: [{ from: 1, to: 10, amount: '5' }, { from: 10, amount: '4' }])).to include(%w[tiers overlap])
    expect(codes('fee', amount: '1.500,00', per: 'order', required: true)).to eq([%w[amount invalid]])
    expect(codes('discount', percent: '101', combine: 'sum')).to eq([%w[percent invalid]])
  end

  it 'drops whatever it does not know' do
    terms = described_class.new(account, 'fee', amount: '9', per: 'order', required: true, formula: 'system("x")').to_h

    expect(terms.keys).to match_array(%w[scope conditions amount per required])
  end

  it 'refuses a circumstance that the kind does not have' do
    expect(codes('minimum', measure: 'subtotal', value: '50', conditions: [{ field: 'subtotal', op: 'gt', value: '1' }]))
      .to eq([%w[conditions not_allowed]])
  end
end
