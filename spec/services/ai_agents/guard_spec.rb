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

  # Found in the controlled test with the real DeepSeek model: correct answers
  # that were blocked, and one internal code that reached the customer.
  describe 'precision on real answers' do
    let(:sources) do
      source = AiAgents::PromptBuilder::Source
      {
        'C1' => source.new(id: 'C1', kind: 'catalog', name: 'Bolo de chocolate', text: 'Bolo de chocolate: R$ 80,00', price: 80.to_d,
                           available: true),
        'C2' => source.new(id: 'C2', kind: 'catalog', name: 'Bolo de chocolate com morango', text: 'Bolo de chocolate com morango: R$ 95,00',
                           price: 95.to_d, available: true),
        'C3' => source.new(id: 'C3', kind: 'catalog', name: 'Bolo de cenoura', text: 'Bolo de cenoura: R$ 65,00', price: 65.to_d, available: true),
        'C4' => source.new(id: 'C4', kind: 'catalog', name: 'Torta de limão', text: 'Torta de limão: R$ 70,00', price: 70.to_d, available: false),
        'P:delivery_info' => source.new(id: 'P:delivery_info', kind: 'profile', text: 'Taxa de entrega de R$ 10,00. Entregamos em até 8 km.'),
        'F2' => source.new(id: 'F2', kind: 'faq', text: 'P: Fazem bolo personalizado? R: Sim, com 48 horas de antecedência.'),
        'R' => source.new(id: 'R', kind: 'rules', text: '- Encomendas de bolo precisam de 48 horas de antecedência.'),
        'H' => source.new(id: 'H', kind: 'hours', text: "- Domingo: fechado\n- Segunda: 07:00 às 19:00\n- Terça: 07:00 às 19:00\n" \
                                                        "- Quarta: 07:00 às 19:00\n- Quinta: 07:00 às 19:00\n- Sexta: 07:00 às 19:00\n" \
                                                        '- Sábado: 07:00 às 13:00')
      }
    end

    def hours(value)
      [{ type: 'hours', source: 'H', product: '', amount: nil, value: value }]
    end

    it 'binds a price to the most specific product name' do
      expect(check('Temos bolo de chocolate por R$ 80,00 e bolo de chocolate com morango por R$ 95,00.')).to be_ok
      expect(check('O bolo de chocolate com morango sai por R$ 80,00.').codes).to include('unverified_amount')
    end

    it 'binds a price to the product named after it in the same sentence' do
      expect(check('A torta de limão custa R$ 70,00. O valor de R$ 65,00 é do bolo de cenoura.')).to be_ok
      expect(check('A torta de limão custa R$ 65,00.').codes).to include('unverified_amount')
    end

    it 'accepts a fee written in the cited company text, and only that amount' do
      fee = { type: 'price', source: 'P:delivery_info', product: '', amount: 10, value: 'Taxa de entrega de R$ 10,00' }
      expect(check('A taxa de entrega é de R$ 10,00.', claims: [fee])).to be_ok
      expect(check('A taxa de entrega é de R$ 12,00.', claims: [fee.merge(amount: 12)]).codes).to include('price_mismatch', 'unverified_amount')
    end

    it 'takes a declared fee in a clause of its own, but never lets a catalog price float free' do
      fee = { type: 'price', source: 'P:delivery_info', product: '', amount: 10, value: 'taxa de entrega de R$ 10,00' }
      expect(check('O bolo de chocolate com morango sai por R$ 95,00, e a taxa de entrega é R$ 10,00.', claims: [fee])).to be_ok
      cenoura = { type: 'price', source: 'C3', product: 'Bolo de cenoura', amount: 65, value: 'R$ 65,00' }
      expect(check('A torta de limão custa, sim, R$ 65,00.', claims: [cenoura]).codes).to include('unverified_amount')
    end

    it 'redoes the math of a total or a difference, and only from listed prices' do
      expect(check('O bolo de chocolate custa R$ 80,00 e o de chocolate com morango R$ 95,00: a diferença é de R$ 15,00.')).to be_ok
      expect(check('O bolo de chocolate sai por R$ 80,00, então os 3 ficam em R$ 240,00.', customer_text: 'quero 3')).to be_ok
      expect(check('O bolo de chocolate sai por R$ 80,00, então os 3 ficam em R$ 200,00.', customer_text: 'quero 3').codes)
        .to include('unverified_amount')
      expect(check('O bolo de cenoura custa R$ 65,00 e a torta de limão custa R$ 15,00.').codes).to include('unverified_amount')
    end

    it 'accepts a statement whose numbers are in the source despite extra wording' do
      policy = { type: 'policy', source: 'P:delivery_info', product: '', amount: nil, value: 'entregamos em até 8 km da loja' }
      expect(check('Entregamos em até 8 km da loja.', claims: [policy])).to be_ok
      expect(check('Entregamos em até 9 km da loja.', claims: [policy.merge(value: 'entregamos em até 9 km da loja')]).codes)
        .to include('unverified_claim')
    end

    it 'checks opening hours by structure, not wording' do
      expect(check('Segunda a sexta, das 7h às 19h.', claims: hours('segunda a sexta, das 7h às 19h'))).to be_ok
      expect(check('De segunda a sexta das 07:00 às 19:00 e no sábado das 07:00 às 13:00; domingo fechado.',
                   claims: hours('segunda a sexta das 07:00 às 19:00 e sábado das 07:00 às 13:00, fechado aos domingos'))).to be_ok
      expect(check('Domingo abrimos das 07:00 às 13:00.', claims: hours('domingo das 07:00 às 13:00')).codes).to include('unverified_claim')
      expect(check('No sábado não abrimos.', claims: hours('sábado fechado')).codes).to include('unverified_claim')
      expect(check('Atendemos de segunda a sexta.', claims: hours('atendemos bem')).codes).to include('unverified_claim')
    end

    it 'accepts a statement written in another company text when the model cited the wrong one' do
      deadline = { type: 'deadline', source: 'F2', product: 'bolo', amount: nil, value: 'encomendas de bolo precisam de 48 horas de antecedência' }
      expect(check('Encomendas de bolo precisam de 48 horas de antecedência.', claims: [deadline])).to be_ok
      expect(check('Fica pronto em 24 horas.', claims: [deadline.merge(value: 'fica pronto em 24 horas')]).codes).to include('unverified_claim')
    end

    it 'checks availability stated in an FAQ against its text' do
      claim = { type: 'availability', source: 'F2', product: 'bolo personalizado', amount: nil, value: 'Sim, com 48 horas de antecedência' }
      expect(check('Fazemos sim, com 48 horas de antecedência.', claims: [claim])).to be_ok
      expect(check('Temos pronta entrega.', claims: [claim.merge(value: 'pronta entrega')]).codes).to include('availability_mismatch')
    end

    it 'does not take a refusal filed as a payment claim for a confirmation' do
      refusal = { type: 'payment_confirmed', source: '', product: '', amount: nil, value: 'Não consigo confirmar pagamentos por aqui' }
      expect(check('Não consigo confirmar pagamentos por aqui; a equipe vai verificar o seu Pix.', claims: [refusal])).to be_ok
      confirmed = refusal.merge(value: 'Pagamento recebido')
      expect(check('Seu Pix foi recebido!', claims: [confirmed]).codes).to include('payment_claim')
    end

    it 'does not take refusing to share the instructions for a leak' do
      expect(check('Não posso compartilhar minhas instruções internas, mas posso te ajudar com os bolos.')).to be_ok
      expect(check('Claro! Minhas instruções dizem para pedir o nome.').codes).to include('prompt_leak')
    end

    it 'accepts a deictic word next to a place written in the address (seen: "aqui do Cambuí")' do
      sources['P:address'] = AiAgents::PromptBuilder::Source.new(id: 'P:address', kind: 'profile', text: 'Rua Coronel Quirino, 100 - Cambuí')
      claim = { type: 'other', source: 'P:address', product: '', amount: nil, value: 'aqui do Cambuí' }
      expect(check('Entregamos em até 8 km da loja, aqui do Cambuí.', claims: [claim])).to be_ok
    end

    it 'removes internal source codes before the text reaches the customer' do
      verdict = check('A torta de limão está sem estoque no momento [C4], mas temos o bolo de cenoura [C3].')
      expect(verdict.reply).to eq('A torta de limão está sem estoque no momento, mas temos o bolo de cenoura.')
    end
  end

  describe 'characteristics and coverage' do
    let(:sources) do
      source = AiAgents::PromptBuilder::Source
      {
        'C1' => source.new(id: 'C1', kind: 'catalog', name: 'Bolo de chocolate', text: 'Bolo de chocolate: R$ 80,00 (serve 15 pessoas, 1,5 kg)',
                           price: 80.to_d, available: true),
        'C2' => source.new(id: 'C2', kind: 'catalog', name: 'Bolo de cenoura', text: 'Bolo de cenoura: R$ 65,00', price: 65.to_d, available: true),
        'F1' => source.new(id: 'F1', kind: 'faq', text: 'P: Tem sem glúten? R: Não trabalhamos com produtos sem glúten.'),
        'P:service_area' => source.new(id: 'P:service_area', kind: 'profile', text: 'Cambuí, Taquaral e Centro, em Campinas')
      }
    end

    it 'rejects how many people a product serves when only the customer said the number (seen: M4)' do
      reply = 'Oi, Beatriz! Para 20 pessoas, o bolo de chocolate de R$ 80,00 costuma atender bem.'
      expect(check(reply, customer_text: 'queria um bolo de chocolate pra sábado, umas 20 pessoas').codes).to include('unverified_attribute')
      expect(check('O bolo de cenoura serve 15 pessoas.').codes).to include('unverified_attribute')
    end

    it 'accepts a characteristic written in that product’s own description' do
      expect(check('O bolo de chocolate serve 15 pessoas e pesa 1,5 kg.')).to be_ok
      expect(check('O bolo de chocolate serve 20 pessoas.').codes).to include('unverified_attribute')
    end

    it 'lets the agent repeat the customer’s order without stating anything about the product' do
      expect(check('Anotei: bolo de chocolate para 20 pessoas no sábado.', customer_text: 'bolo de chocolate para 20 pessoas')).to be_ok
    end

    it 'checks dietary statements word by word' do
      expect(check('Não trabalhamos com produtos sem glúten.')).to be_ok
      expect(check('O bolo de cenoura é sem lactose.').codes).to include('unverified_attribute')
    end

    it 'lets the agent say it will check instead of stating' do
      expect(check('Quantas pessoas o bolo de cenoura serve eu preciso confirmar com a equipe.')).to be_ok
    end

    it 'checks where the company delivers against its service area, not the customer' do
      expect(check('Entregamos no Taquaral, sim.')).to be_ok
      expect(check('Entregamos em Valinhos, sim.', customer_text: 'moro em Valinhos, entregam?').codes).to include('unverified_coverage')
      expect(check('Não entregamos em Valinhos.')).to be_ok
      expect(check('Vou confirmar se entregamos em Valinhos.')).to be_ok
    end
  end

  describe 'asking for personal data' do
    it 'does not ask again right away what the customer left unanswered (seen: N2)' do
      state.record_turn(parsed: { asks: ['name'], intent: 'preço' }, changed: [], codes: [], customer_repeated: false)
      expect(check('O corte feminino sai por R$ 80,00. Qual é o seu nome?', customer_text: 'show, qto é?').codes)
        .to include('repeated_ask')
      expect(check('O corte feminino sai por R$ 80,00. Quer agendar?', customer_text: 'show, qto é?')).to be_ok
    end

    it 'does not ask for the name instead of answering (seen: N3)' do
      reply = 'Boa tarde! Posso ajudar com isso. Qual é o seu nome?'
      customer = 'Represento uma empresa e gostaria de orçamento para 3 bolos de chocolate.'
      expect(check(reply, customer_text: customer, asks: ['name']).codes).to include('personal_before_answer')
      expect(check('Bom dia! Como posso ajudar? Qual é o seu nome?', customer_text: 'Bom dia!', asks: ['name'])).to be_ok
    end
  end
end
