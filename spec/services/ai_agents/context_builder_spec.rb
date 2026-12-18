require 'rails_helper'

# The knowledge base feeds the same pipeline: retrieved pieces become sources in
# the prompt registry ([K...]), and AiAgents::Guard checks a reply against them
# exactly as it checks the FAQ, the company texts and the catalog.
RSpec.describe AiAgents::ContextBuilder do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:agent) { create(:ai_agent, account: account, inbox: inbox) }
  let(:facts) { AiAgents::Memory::FactSet.new({}) }
  let(:state) { AiAgents::Memory::ConversationState.new({}) }

  def ready_text_source(text)
    source = AiKnowledgeSource.create!(account: account, ai_agent: agent, name: 'Politica', kind: 'text', status: 'ready')
    revision = source.revisions.create!(account: account, number: 1, status: 'ready')
    revision.chunks.create!(account_id: account.id, kind: 'passage',
                            search_text: AiKnowledgeChunk.normalize_for_search(text), data: { 'text' => text })
    source
  end

  def build_context(customer_text)
    history = [{ role: 'user', content: customer_text, at: Time.current }]
    described_class.new(agent: agent, history: history, facts: facts, state: state).build
  end

  def guard_for(context)
    AiAgents::Guard.new(sources: context.sources, rule_lines: context.rule_lines, agent: agent, facts: facts,
                        state: state, recent_replies: context.recent_replies, customer_text: context.customer_text)
  end

  it 'adds the retrieved passage to the prompt with a K code' do
    ready_text_source('Entregamos em até 8 km da loja, em até 40 minutos.')
    context = build_context('Vocês entregam na minha região?')

    expect(context.sources.keys).to include('K1')
    expect(context.sources['K1'].text).to include('8 km')
    expect(context.messages.first[:content]).to include('[K1]')
  end

  it 'strips the K code from the reply, like the other source codes' do
    ready_text_source('Entregamos em até 8 km.')
    context = build_context('Vocês entregam onde?')

    verdict = guard_for(context).check(
      { reply: 'Sim, entregamos em até 8 km [K1].', handoff: false, claims: [], asks: [], introduces_self: false }
    )

    expect(verdict.reply).to eq('Sim, entregamos em até 8 km.')
  end

  it 'retrieves nothing when the customer is silent' do
    ready_text_source('Entregamos em até 8 km.')
    context = build_context('   ')
    expect(context.sources.keys).not_to include('K1')
  end

  it 'does not let a document price override a catalog product price' do
    create(:catalog_product, account: account, name: 'Bolo de chocolate', sku: 'A1', price: 50)

    document = AiKnowledgeSource.create!(account: account, ai_agent: agent, name: 'Tabela', kind: 'document', status: 'ready')
    revision = document.revisions.create!(account: account, number: 1, status: 'ready')
    revision.chunks.create!(account_id: account.id, kind: 'row',
                            data: { 'headers' => %w[Produto Preco], 'values' => ['Bolo de chocolate', '65'] },
                            search_text: AiKnowledgeChunk.normalize_for_search('Produto Bolo de chocolate Preco 65'))

    context = build_context('Quanto custa o bolo de chocolate?')
    # The catalog price is the one in the prompt (kind catalog), the document row is a text.
    expect(context.sources.values.find { |source| source.kind == 'catalog' }.price).to eq(50.to_d)

    # Quoting the document price for the catalog product fails the guard: the
    # catalog prevails and the conflict is not resolved silently.
    verdict = guard_for(context).check(
      { reply: 'O bolo de chocolate custa R$ 65,00.', handoff: false, claims: [], asks: [], introduces_self: false }
    )
    expect(verdict.ok?).to be(false)
  end
end
