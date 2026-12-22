require 'rails_helper'

# The version in use pins which knowledge revisions the agent searches: a new
# or replaced file lands in the draft (testable in the Laboratory) and only
# reaches customers when the draft is published. Turning a source off, deleting
# it or letting it expire takes effect at once, for every version.
RSpec.describe AiAgents::Knowledge::Pin do
  let(:account) { create(:account) }
  let(:agent) { create(:ai_agent, account: account, name: 'Lia') }
  let(:versions) { AiAgents::Versions.new(agent) }

  before { versions.start! }

  def ready_source(text, number: 1)
    source = AiKnowledgeSource.create!(account: account, ai_agent: agent, name: 'Notas', kind: 'text', status: 'ready')
    revision = source.revisions.create!(account: account, number: number, status: 'ready')
    revision.chunks.create!(account_id: account.id, kind: 'passage',
                            search_text: AiKnowledgeChunk.normalize_for_search(text), data: { 'text' => text })
    [source, revision]
  end

  def pinned_ids
    agent.reload.knowledge_revision_ids_for_search
  end

  it 'pins a new revision into the draft, not into what customers read' do
    source, revision = ready_source('Entregamos em Cambuí.')
    described_class.new(agent).add(revision)

    expect(pinned_ids).to eq([])
    expect(search('entregamos em cambui')).to be_empty
    expect(versions.draft.config.dig('knowledge', 'revision_ids')).to eq([revision.id])
    expect(source.reload.usable?).to be(true)
  end

  it 'keeps all revisions when adding sources before the first publish' do
    _, first = ready_source('Entregamos no centro.')
    _, second = ready_source('Aceitamos dinheiro.')
    pin = described_class.new(agent)

    pin.add(first)
    pin.add(second)

    expect(versions.draft.config.dig('knowledge', 'revision_ids')).to contain_exactly(first.id, second.id)
  end

  it 'lets the draft be tested with the new revision before publishing' do
    _source, first = ready_source('Entregamos em Cambuí.', number: 1)
    described_class.new(agent).add(first)
    versions.publish!
    _source2, second = ready_source('Entregamos so na loja.', number: 2)
    described_class.new(agent).replace(first, second)

    # The published version keeps answering with the old revision.
    expect(AiAgents::Runtime.build(agent).knowledge_revision_ids).to be_nil
    expect(pinned_ids).to eq([first.id])

    # The Laboratory (which applies the draft config) uses the new one.
    draft_config = versions.draft.config
    preview = AiAgents::Runtime.build(agent, config: draft_config)
    expect(preview.knowledge_revision_ids).to eq([second.id])
  end

  it 'promotes the pinned set to customers when the draft is published' do
    _source, first = ready_source('Entregamos em Cambuí.', number: 1)
    described_class.new(agent).add(first)
    versions.publish!
    _source2, second = ready_source('Entregamos so na loja.', number: 2)
    described_class.new(agent).replace(first, second)
    versions.publish!

    expect(pinned_ids).to eq([second.id])
  end

  it 'lets a deactivated, expired or deleted source stop answering without a publish' do
    source, revision = ready_source('Promocao de bolo ate amanha.')
    described_class.new(agent).add(revision)
    versions.publish!

    source.update!(active: false)
    expect(search('promocao de bolo')).to be_empty

    source.update!(active: true, expires_at: 1.day.ago)
    expect(search('promocao de bolo')).to be_empty

    source.update!(expires_at: nil, discarded_at: Time.current)
    expect(search('promocao de bolo')).to be_empty
  end

  def search(query)
    AiAgents::Knowledge::Retriever.new(account, query: query, revision_ids: pinned_ids).call
  end
end
