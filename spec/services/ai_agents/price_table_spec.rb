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

  it 'does not ask for the condition of another column' do
    row = 'linha 2, Oficina: Serigrafia | Duração: 2 horas | Preço em dia de semana: R$ 80 | Preço em sábado: R$ 100'
    expect(codes('quanto tempo dura a oficina de serigrafia?', 'A oficina de serigrafia dura 2 horas.', row)).to be_empty
  end

  it 'takes any day of the list the price is for, and no other' do
    row = 'linha 2, Oficina: Serigrafia | Preço em dia de semana: R$ 80 | Preço em sábado, domingo e feriado: R$ 100'
    expect(codes('quanto é a oficina de serigrafia no domingo?', 'No domingo a oficina de serigrafia sai por R$ 100,00.', row)).to be_empty
    expect(codes('how much is the serigrafia workshop on Sunday?', 'The oficina de serigrafia on Sunday is R$ 100,00.', row)).to be_empty
    expect(codes('quanto é a oficina de serigrafia na terça?', 'Na terça a oficina de serigrafia sai por R$ 100.', row)).to include('wrong_context')
  end

  describe 'calculations in steps' do
    let(:plans) { 'linha 4, Sala: Estúdio | Diária: R$ 80 | Semana (7 dias): R$ 420 | Taxa de limpeza: R$ 60' }
    let(:ages) { 'Crianças de até 3 anos não pagam. De 4 a 9 anos pagam metade do preço. Ingresso: R$ 40,00 por pessoa. Seguro: R$ 5,00 por pessoa.' }

    it 'reads the column named next to each amount' do
      expect(codes('quanto fica uma semana no estúdio com a limpeza?',
                   'A semana no Estúdio é R$ 420,00 e a taxa de limpeza é R$ 60,00: total de R$ 480,00.', plans)).to be_empty
      expect(codes('quanto fica uma semana no estúdio com a limpeza?', 'A semana no Estúdio é R$ 60,00 e a taxa de limpeza é R$ 420,00.', plans))
        .to include('unverified_amount')
    end

    it 'follows half prices, quantities and sums, and refuses a wrong step' do
      asked = 'somos 2 adultos e uma criança de 6, quanto fica com o seguro?'
      reply = 'O ingresso é R$ 40,00 por pessoa: 2 adultos dão R$ 80,00 e a criança paga metade, R$ 20,00. O seguro é R$ 5,00 por pessoa, ' \
              '3 x R$ 5,00 = R$ 15,00. Total: R$ %s.'
      expect(codes(asked, format(reply, '115,00'), ages)).to be_empty
      expect(codes(asked, format(reply, '119,00'), ages)).to include('unverified_amount')
    end

    it 'multiplies a large quantity the customer gave' do
      reply = 'Na faixa de 1000 unidades ou mais, cada panfleto couchê sai a R$ 1,00: 1500 dão R$ %s.'
      expect(codes('quanto dá 1500 panfletos?', format(reply, '1.500,00'), table)).to be_empty
      expect(codes('quanto dá 1500 panfletos?', format(reply, '1.700,00'), table)).to include('unverified_amount')
    end
  end
end
