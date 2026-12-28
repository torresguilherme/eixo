require 'rails_helper'
require 'support/knowledge_fixtures'

RSpec.describe AiAgents::Knowledge::Ingestion do
  let(:account) { create(:account) }
  let(:agent) { create(:ai_agent, account: account) }

  def source_with_file(name:, kind: 'document', content: nil, path: nil)
    source = AiKnowledgeSource.create!(account: account, ai_agent: agent, name: name, kind: kind)
    revision = source.revisions.create!(account: account, number: 1, byte_size: (content || File.binread(path)).bytesize)
    revision.file.attach(io: StringIO.new(content || File.binread(path)), filename: name)
    source
  end

  it 'extracts a document into chunks and marks the source ready' do
    path = KnowledgeFixtures.docx(paragraphs: ['Entregamos em até 5 km.'],
                                  tables: [[%w[Produto Preco], ['Bolo de chocolate', 'R$ 45,00']]])
    source = source_with_file(name: 'tabela.docx', path: path)

    described_class.new(source).perform

    source.reload
    expect(source.status).to eq('ready')
    expect(source.current_revision.status).to eq('ready')
    expect(source.current_revision.chunks.rows.count).to eq(1)
    expect(source.current_revision.chunks.passages.count).to eq(1)
  end

  it 'keeps every spreadsheet row as one closed block with its origin' do
    path = KnowledgeFixtures.xlsx('Precos' => [%w[Codigo Produto Preco], ['A1', 'Bolo', '65.9']])
    source = source_with_file(name: 'planilha.xlsx', path: path)

    described_class.new(source).perform

    chunk = source.reload.current_revision.chunks.rows.first
    expect(chunk.data['headers']).to eq(%w[Codigo Produto Preco])
    expect(chunk.data['values']).to eq(['A1', 'Bolo', '65.9'])
    expect(chunk.sheet).to eq('Precos')
    expect(chunk.row_number).to eq(2)
  end

  it 'records a comprehensible reason when the file is refused' do
    source = source_with_file(name: 'antigo.doc', path: KnowledgeFixtures.legacy_office)

    described_class.new(source).perform

    source.reload
    expect(source.status).to eq('failed')
    expect(source.failure_reason).to eq('legacy_office')
    expect(source.metadata['detail']).to eq('doc')
  end

  it 'indexes a queued PDF with readable text' do
    source = source_with_file(name: 'manual.pdf', path: Rails.root.join('spec/assets/sample.pdf'))

    AiAgents::Knowledge::ProcessJob.perform_now(source.id)

    expect(source.reload.status).to eq('ready')
    expect(source.current_revision.chunks.passages.first.data.fetch('text')).to be_present
  end

  it 'refuses a scanned PDF from a queued revision' do
    source = source_with_file(name: 'digitalizado.pdf', path: KnowledgeFixtures.scanned_pdf)

    described_class.new(source).perform

    revision = source.revisions.last
    expect(source.reload.failure_reason).to eq('scanned_pdf')
    expect(revision.reload).to have_attributes(status: 'failed', failure_reason: 'scanned_pdf')
    expect(revision.file).to be_attached
  end

  it 'keeps indexed knowledge available when a queued PDF replacement is refused' do
    source = source_with_file(name: 'manual.txt', content: 'Original text')
    described_class.new(source).perform
    original = source.revisions.last
    replacement = source.revisions.create!(account: account, number: 2)
    File.open(KnowledgeFixtures.scanned_pdf) do |file|
      replacement.file.attach(io: file, filename: 'manual.txt')
    end
    replacement.update!(byte_size: replacement.file.byte_size)

    AiAgents::Knowledge::ProcessJob.perform_now(source.id)

    expect(source.reload).to have_attributes(status: 'ready', failure_reason: 'scanned_pdf')
    expect(original.reload).to be_ready
    expect(original.chunks.first.data).to eq('text' => 'Original text')
    expect(replacement.reload).to have_attributes(status: 'failed', failure_reason: 'scanned_pdf')
    expect(replacement.file).to be_attached
  end

  it 'leaves a completed PDF revision intact when an old job runs again' do
    source = source_with_file(name: 'manual.pdf', path: KnowledgeFixtures.scanned_pdf)
    revision = source.revisions.last
    revision.update!(status: 'ready')
    source.update!(status: 'ready')

    AiAgents::Knowledge::ProcessJob.perform_now(source.id)

    expect(source.reload).to have_attributes(status: 'ready')
    expect(revision.reload).to be_ready
    expect(revision.file).to be_attached
  end

  it 'opens a conflict when a spreadsheet disagrees with the catalog' do
    create(:catalog_product, account: account, name: 'Bolo de chocolate', sku: 'A1', price: 50)
    path = KnowledgeFixtures.xlsx('Precos' => [%w[Codigo Produto Preco], ['A1', 'Bolo de chocolate', '65.9']])
    source = source_with_file(name: 'planilha.xlsx', path: path)

    described_class.new(source).perform

    conflict = source.reload.conflicts.first
    expect(conflict.kind).to eq('price')
    expect(conflict.details['catalog']).to eq(50)
    expect(conflict.details['documented']).to eq(65.9)
  end

  it 'does not open a conflict when price and stock agree' do
    create(:catalog_product, account: account, name: 'Bolo de chocolate', sku: 'A1', price: 50)
    path = KnowledgeFixtures.xlsx('Precos' => [%w[Codigo Produto Preco], ['A1', 'Bolo de chocolate', '50']])
    source = source_with_file(name: 'planilha.xlsx', path: path)

    described_class.new(source).perform

    expect(source.reload.conflicts).to be_empty
  end
end
