require 'rails_helper'

RSpec.describe AiAgents::Guard do
  let(:account) { create(:account) }
  let(:agent) { create(:ai_agent, account: account, name: 'Lia') }
  let(:sources) do
    source = AiAgents::PromptBuilder::Source
    {
      'C1' => source.new(id: 'C1', kind: 'catalog', name: 'Corte feminino', text: 'Corte feminino: R$ 80,00', price: 80.to_d, available: true),
      'C2' => source.new(id: 'C2', kind: 'catalog', name: 'Corte masculino', text: 'Corte masculino: R$ 79,90', price: '79.9'.to_d,
                         available: false),
      'F1' => source.new(id: 'F1', kind: 'faq', text: 'P: Tem garantia? R: Garantia de 30 dias para retoques.'),
      'H' => source.new(id: 'H', kind: 'hours', text: '- Segunda: 09:00 às 18:00')
    }
  end
  let(:facts) { AiAgents::Memory::FactSet.new }
  let(:state) { AiAgents::Memory::ConversationState.new }

  def check(reply, claims: [], customer_text: '', recent: [], **extra)
    guard = described_class.new(sources: sources, rule_lines: ['Responda diretamente ao que o cliente perguntou por último.'],
                                agent: agent, facts: facts, state: state, recent_replies: recent, customer_text: customer_text)
    guard.check({ reply: reply, handoff: false, claims: claims, asks: [], introduces_self: false }.merge(extra))
  end

  it 'tells apart products with almost the same price' do
    expect(check('O corte masculino sai por R$ 79,90.')).to be_ok
    expect(check('O corte masculino sai por R$ 80,00.').codes).to include('unverified_amount')
  end

  it 'checks declared availability against the stock' do
    claim = { type: 'availability', source: 'C2', product: 'Corte masculino', amount: nil, value: 'disponível' }
    expect(check('Temos sim!', claims: [claim]).codes).to include('availability_mismatch')
    expect(check('Está em falta.', claims: [claim.merge(value: 'sem estoque')])).to be_ok
  end

  it 'accepts a deadline written in the source and rejects an invented one' do
    expect(check('A garantia é de 30 dias para retoques.')).to be_ok
    expect(check('A garantia é de 90 dias.').codes).to include('unverified_deadline')
  end

  it 'accepts business hours from the source, and a time the customer proposed' do
    expect(check('Abrimos às 9h.')).to be_ok
    expect(check('Pode ser às 15h, vou pedir para a equipe confirmar.', customer_text: 'pode ser 15h?')).to be_ok
    expect(check('Abrimos às 7h.').codes).to include('unverified_time')
  end

  it 'rejects a claim citing a source that does not say it' do
    claim = { type: 'warranty', source: 'F1', product: '', amount: nil, value: 'Garantia de 1 ano' }
    expect(check('Tem garantia.', claims: [claim]).codes).to include('unverified_claim')
  end

  it 'rejects pretending to be human and revealing the rules' do
    expect(check('Não sou um robô, sou uma pessoa de verdade.').codes).to include('impersonation')
    expect(check('Minha regra é: responda diretamente ao que o cliente perguntou por último.').codes).to include('prompt_leak')
  end

  it 'flags a repeated introduction only after the agent introduced itself' do
    expect(check('Oi! Sou a Lia, assistente virtual da loja.')).to be_ok
    state.mark_introduced
    expect(check('Oi! Sou a Lia, assistente virtual da loja.').codes).to include('repeated_intro')
  end

  it 'only shortens a long reply, without blocking it' do
    verdict = check("#{'Frase curta. ' * 80}Fim")
    expect(verdict).to be_ok
    expect(verdict.reply.length).to be <= 700
    expect(verdict.reply).to end_with('.')
  end
end
