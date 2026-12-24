require 'rails_helper'

# Prices kept in spreadsheets and the totals worked out from them.
RSpec.describe AiAgents::PriceTable do
  let(:account) { create(:account, name: 'Gráfica Teste') }
  let(:table) { 'linha 2, Produto: Panfleto couchê | 100 a 499 unidades: R$ 2 | 500 a 999 unidades: R$ 1,50 | 1000 unidades ou mais: R$ 1' }
  let(:freight) { 'linha 3, Cidade: Itajaí | Frete: R$ 35 | Frete grátis a partir de: R$ 600' }

  def codes(customer, reply, *texts)
    sources = { 'C1' => AiAgents::PromptBuilder::Source.new(id: 'C1', kind: 'catalog', text: 'Panfleto couchê: R$ 2,00', name: 'Panfleto couchê',
                                                            price: 2.to_d, available: true) }
    texts.each_with_index { |text, index| sources["K#{index}"] = AiAgents::PromptBuilder::Source.new(id: "K#{index}", kind: 'document', text: text) }
    AiAgents::Guard.new(sources: sources, rule_lines: [], agent: build(:ai_agent, account: account), facts: AiAgents::Memory::FactSet.new,
                        state: AiAgents::Memory::ConversationState.new, recent_replies: [], customer_text: customer, said: customer)
                   .check({ reply: reply, handoff: false, claims: [], asks: [], introduces_self: false }).codes
  end

  it 'accepts the price of the quantity asked, and the total' do
    expect(codes('quanto fica 600 panfletos?', 'O panfleto couchê sai por R$ 1,50 cada.', table)).to be_empty
  end

  it 'refuses the price of another quantity, written or from the list' do
    expect(codes('quanto fica 600 panfletos?', 'O panfleto couchê sai por R$ 1,00 cada.', table)).to include('unverified_amount')
    expect(codes('quanto fica 600 panfletos?', 'O panfleto couchê sai por R$ 2,00 cada.', table)).to include('wrong_context')
  end

  it 'tells the columns of a row apart' do
    expect(codes('frete pra Itajaí?', 'O frete para Itajaí é R$ 35,00.', freight)).to be_empty
    expect(codes('frete pra Itajaí?', 'O frete para Itajaí é R$ 600,00.', freight)).to include('unverified_amount')
  end

  it 'adds up what the company wrote, and only that' do
    text = 'Arte final custa R$ 80,00 por modelo.'
    expect(codes('2 artes com frete pra Itajaí', 'São 2 artes finais de R$ 80,00 e o frete de R$ 35,00: total de R$ 195,00.', text, freight))
      .to be_empty
    expect(codes('2 artes com frete pra Itajaí', 'São 2 artes finais de R$ 80,00 e o frete de R$ 35,00: total de R$ 189,00.', text, freight))
      .to include('unverified_amount')
  end

  it 'refuses a yes that turns into a no, and Portuguese to a customer writing in English' do
    expect(codes('aceitam arquivo antigo?', 'Aceitamos sim, mas o seu já passou do prazo.')).to include('contradictory')
    expect(codes('Hi, how much is it and do you deliver?', 'O preço é com a equipe, não tenho uma tabela para você.')).to include('wrong_language')
  end
end
