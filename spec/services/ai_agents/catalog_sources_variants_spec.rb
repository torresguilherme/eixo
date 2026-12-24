require 'rails_helper'

RSpec.describe AiAgents::CatalogSources do
  let(:account) { create(:account) }
  let(:shirt) { create(:catalog_product, account: account, name: 'Camiseta', price: 40, track_inventory: true, stock_quantity: 5) }

  def variant(name, price, **extra)
    CatalogProductVariant.create!(account: account, catalog_product: shirt, name: name, price: price, stock_quantity: 3, **extra)
  end

  it 'gives the price of each variant instead of the one of the product' do
    variant('P', 40)
    variant('GG', 52, stock_quantity: 0)
    variant('Antiga', 10, active: false)

    sources = described_class.new(account).perform
    expect(sources.map { |source| [source.name, source.price, source.available] }).to eq([['Camiseta - P', 40, true], ['Camiseta - GG', 52, false]])
  end

  it 'keeps the product when the variants have no price of their own' do
    variant('Azul', 0)
    expect(described_class.new(account).perform.map(&:name)).to eq(['Camiseta'])
  end

  it 'never lists a variant of another company' do
    variant('P', 40)
    expect(described_class.new(create(:account)).perform).to eq([])
  end
end
