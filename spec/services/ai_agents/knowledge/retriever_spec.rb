require 'rails_helper'

RSpec.describe AiAgents::Knowledge::Retriever do
  let(:account) { create(:account) }
  let(:other_account) { create(:account) }
  let(:agent) { create(:ai_agent, account: account) }

  def ready_source(text, name: 'Notas', kind: 'text')
    source = AiKnowledgeSource.create!(account: account, ai_agent: agent, name: name, kind: kind, status: 'ready')
    revision = source.revisions.create!(account: account, number: 1, status: 'ready')
    revision.chunks.create!(account_id: account.id, kind: 'passage',
                            search_text: AiKnowledgeChunk.normalize_for_search(text), data: { 'text' => text })
    source
  end

  def row_source(headers, values)
    source = AiKnowledgeSource.create!(account: account, ai_agent: agent, name: 'Precos', kind: 'document', status: 'ready')
    revision = source.revisions.create!(account: account, number: 1, status: 'ready')
    text = headers.each_with_index.map { |header, index| "#{header} #{values[index]}".strip }.join(' | ')
    revision.chunks.create!(account_id: account.id, kind: 'row', data: { 'headers' => headers, 'values' => values },
                            search_text: AiKnowledgeChunk.normalize_for_search(text))
    source
  end

  def search(query)
    described_class.new(account, query: query).call
  end

  it 'finds a passage ignoring accents and case' do
    ready_source('Entregamos em Cambuí até as 22h.')
    expect(search('cambui')).not_to be_empty
  end

  it 'finds the singular when the customer types the plural (stemming)' do
    ready_source('Nosso bolo de chocolate é famoso.')
    expect(search('bolos de chocolate')).not_to be_empty
  end

  it 'ranks a full-text match on both words above a partial match' do
    partial = ready_source('Café expresso', name: 'Bebidas').chunks.sole
    exact = ready_source('Cafés SKU1234', name: 'Catálogo').chunks.sole
    query = AiKnowledgeChunk.normalize_for_search('CAFÉ SKU123')

    expect(account.ai_knowledge_chunks.full_text(query).to_a).to eq([exact, partial])
  end

  it 'finds only the new search text after a piece is updated' do
    piece = ready_source('SKU1234').chunks.sole
    chunks = account.ai_knowledge_chunks
    expect(chunks.full_text('sku123').to_a).to eq([piece])

    piece.update!(search_text: 'abc5678')

    expect(chunks.full_text('sku123')).to be_empty
    expect(chunks.full_text('abc567').to_a).to eq([piece])
  end

  it 'finds a product by a similar name through trigram' do
    piece = ready_source('Luminária').chunks.sole

    expect(account.ai_knowledge_chunks.full_text('luminra')).to be_empty
    expect(search('luminra').map(&:piece)).to eq([piece])
  end

  it 'returns a spreadsheet row whole, with headers and values' do
    row_source(%w[Codigo Produto Preco], %w[A1 Bolo 45])
    hit = search('bolo').first

    expect(hit.piece.kind).to eq('row')
    expect(hit.piece.data['headers']).to eq(%w[Codigo Produto Preco])
    expect(hit.piece.data['values']).to eq(%w[A1 Bolo 45])
  end

  it 'never returns a source from another company' do
    other = AiKnowledgeSource.create!(account: other_account, name: 'Segredo', kind: 'text', status: 'ready')
    revision = other.revisions.create!(account: other_account, number: 1, status: 'ready')
    revision.chunks.create!(account_id: other_account.id, kind: 'passage', search_text: 'segredo industrial')

    expect(search('segredo')).to be_empty
  end

  it 'ignores a deactivated source' do
    ready_source('Entregamos em Cambuí.')
    account.ai_knowledge_sources.last.update!(active: false)

    expect(search('cambui')).to be_empty
  end

  it 'excludes the exact sheet row of an open conflict recorded without a chunk id' do
    source = row_source(%w[Codigo Produto Preco], %w[L01 Luminaria 45])
    chunk = source.chunks.sole
    chunk.update!(sheet: 'Varejo', row_number: 3)
    other_row = chunk.dup
    other_row.update!(sheet: 'Outro')
    conflict = source.conflicts.create!(account: account, kind: 'price', details: { 'row' => 'Varejo#3', 'sheet' => 'Varejo' })

    expect(search('luminaria').map(&:piece)).to contain_exactly(other_row)
    expect(AiKnowledgeChunk.where(id: chunk.id).without_open_conflicts(account.id)).to be_empty

    conflict.update!(status: 'resolved')

    expect(search('luminaria').map(&:piece)).to contain_exactly(chunk, other_row)
  end

  it 'ignores an expired source' do
    ready_source('Promoção de bolo válida até ontem.')
    account.ai_knowledge_sources.last.update!(expires_at: 1.day.ago)

    expect(search('promocao de bolo')).to be_empty
  end

  it 'ignores a source that is not ready' do
    source = AiKnowledgeSource.create!(account: account, name: 'Rascunho', kind: 'text', status: 'processing')
    revision = source.revisions.create!(account: account, number: 1, status: 'processing')
    revision.chunks.create!(account_id: account.id, kind: 'passage', search_text: 'rascunho')

    expect(search('rascunho')).to be_empty
  end

  it 'caps results at the limit' do
    12.times { |i| ready_source("Produto especial numero #{i}") }

    expect(search('produto especial').size).to be <= AiAgents::Knowledge::Retriever::MAX_RESULTS
  end

  it 'returns nothing for a blank query' do
    ready_source('Entregamos em Cambuí.')
    expect(search('   ')).to eq([])
  end
end
