require 'rails_helper'

RSpec.describe AiAgents::VersionDiff do
  it 'shows an explicit false when the draft disables catalog use' do
    published = { 'use_catalog' => true }
    draft = { 'use_catalog' => false }

    expect(described_class.new(published, draft).changes).to eq([{ field: 'use_catalog', before: true, after: false }])
  end

  it 'names the documents that came in, left or got a new edition' do
    account = create(:account)
    editions = lambda do |name, count|
      source = AiKnowledgeSource.create!(account: account, name: name, kind: 'text', status: 'ready')
      Array.new(count) { |index| source.revisions.create!(account: account, number: index + 1, status: 'ready').id }
    end
    prices = editions.call('Preços', 2)
    warranty = editions.call('Garantia', 1)
    pinned = ->(ids) { { 'knowledge' => { 'revision_ids' => ids } } }

    expect(described_class.new(pinned.call([prices.first]), pinned.call([prices.last] + warranty)).changes)
      .to eq([{ field: 'knowledge', before: ['Preços'], after: ['Garantia', 'Preços (2)'] }])
    expect(described_class.new(pinned.call(prices), pinned.call(prices)).changes).to be_empty
  end
end
