require 'rails_helper'

# Right answers a real model wrote and the checks refused (December 2026 evaluation), next
# to the wrong ones that look like them. The company here is not one of the evaluation's.
RSpec.describe AiAgents::Guard do
  let(:agent) { create(:ai_agent, name: 'Lia') }
  let(:sources) do
    [['Sofá Bromélia 3 lugares', 2100], ['Poltrona Bromélia', 640], ['Almofada (unidade)', 45], ['Banho e escova gato', 90],
     ['Banho gato', 60], ['Aula avulsa (hora)', 70]].each_with_index.to_h do |(name, price), index|
      ["C#{index}", source("C#{index}", 'catalog', "#{name}: R$ #{price},00", name: name, price: price.to_d, available: name.exclude?('Poltrona'))]
    end.merge(
      'P:payment_methods' => source('P:payment_methods', 'profile', 'Cartão em até 10x sem juros'),
      'P:delivery_info' => source('P:delivery_info', 'profile', 'Entrega por R$ 50,00.'),
      'P:service_area' => source('P:service_area', 'profile', 'Natal e Parnamirim', title: 'Região atendida'),
      'E:name' => source('E:name', 'company', 'Casa Bromélia'),
      'K1' => source('K1', 'document', 'Sofá Bromélia: pés de madeira. Sala: até 8 pessoas. Capa removível somente no Sofá Bromélia.'),
      'K2' => source('K2', 'document', 'linha 3, Serviço: Impermeabilização | Preço: 180,00 | Garantia: 6 meses')
    )
  end
  let(:state) { AiAgents::Memory::ConversationState.new }
  let(:facts) { AiAgents::Memory::FactSet.new }

  def source(id, kind, text, **extra)
    AiAgents::PromptBuilder::Source.new(id: id, kind: kind, text: text, **extra)
  end

  def codes(reply, customer: '', recent: [], said: nil, **extra)
    described_class.new(sources: sources, rule_lines: [], agent: agent, facts: facts, state: state, recent_replies: recent,
                        customer_text: customer, said: said)
                   .check({ reply: reply, handoff: false, claims: [], asks: [], introduces_self: false }.merge(extra)).codes
  end

  def claim(type, source, value, product: '', amount: nil)
    { type: type, source: source, product: product, amount: amount, value: value }
  end

  describe 'amounts worked out from the list' do
    it 'accepts a basket with quantities and refuses a wrong total' do
      reply = 'O Sofá Bromélia 3 lugares sai por R$ 2.100,00 e a Almofada, R$ 45,00. Com 4 almofadas, o total fica R$ %s.'
      expect(codes(format(reply, '2.280,00'))).to be_empty
      expect(codes(format(reply, '2.180,00'))).to include('unverified_amount')
    end

    it 'uses the count the customer gave earlier' do
      reply = 'O Sofá Bromélia com as almofadas fica R$ 2.235,00 no total.'
      expect(codes(reply, said: 'quero 3 almofadas')).to be_empty
      expect(codes(reply, said: 'quero 2 almofadas')).to include('unverified_amount')
    end

    it 'adds a fee only when the company wrote it' do
      fee = claim('price', 'P:delivery_info', 'entrega por R$ 50,00', amount: 50.0)
      expect(codes('O Sofá Bromélia com a entrega de R$ 50,00 fica R$ 2.150,00 no total.', claims: [fee])).to be_empty
      expect(codes('O Sofá Bromélia com a entrega fica R$ 2.150,00 no total.')).to include('unverified_amount')
    end

    it 'divides into the instalments the company offers' do
      expect(codes('O Sofá Bromélia custa R$ 2.100,00, em 10x sem juros fica R$ 210,00 por parcela.')).to be_empty
      expect(codes('O Sofá Bromélia custa R$ 2.100,00, em 10x sem juros fica R$ 190,00 por parcela.')).to include('unverified_amount')
      expect(codes('O Sofá Bromélia custa R$ 2.100,00, em 20x sem juros fica R$ 105,00 por parcela.')).to include('unverified_condition')
    end

    it 'works out the share the company asks for, and irregular plurals' do
      sources['C7'] = source('C7', 'catalog', 'Garçom adicional: R$ 220,00', name: 'Garçom adicional', price: 220.to_d, available: true)
      sources['R'] = source('R', 'rules', '- Sinal de 30% para reservar.')
      expect(codes('Três garçons adicionais ficam em R$ 660,00.')).to be_empty
      expect(codes('Três garçons adicionais ficam em R$ 600,00.')).to include('unverified_amount')
      expect(codes('Para o Sofá Bromélia o sinal de 30% fica em R$ 630,00.')).to be_empty
      expect(codes('Para o Sofá Bromélia o sinal de 40% fica em R$ 840,00.')).to include('unverified_discount')
    end

    it 'works out the share of a total of its last message, at the prices of today' do
      sources['R'] = source('R', 'rules', '- Sinal de 30% para reservar.')
      last = 'O Sofá Bromélia com 4 almofadas fica R$ 2.280,00 no total.'
      expect(codes('O sinal é de 30%, o que dá R$ 684,00 sobre esse total.', recent: [last])).to be_empty
      expect(codes('O sinal é de 30%, o que dá R$ 700,00 sobre esse total.', recent: [last])).to include('unverified_amount')
      sources['C0'].price = 2300.to_d
      expect(codes('O sinal é de 30%, o que dá R$ 684,00 sobre esse total.', recent: [last])).to include('unverified_amount')
    end

    it 'repeats the total of its last message, not another' do
      last = 'O Sofá Bromélia com 4 almofadas fica R$ 2.280,00 no total.'
      expect(codes('Prazer, Ivo! O total fica R$ 2.280,00.', recent: [last], said: 'quero 4 almofadas')).to be_empty
      expect(codes('Prazer, Ivo! O total fica R$ 2.100,00.', recent: [last], said: 'quero 4 almofadas')).to include('unverified_amount')
    end

    it 'takes the count of a product from the amount written for it' do
      reply = 'Os dois ficam em R$ 4.200,00 pelo Sofá Bromélia. A Almofada é R$ 45,00, e com duas almofadas o total fica em R$ %s.'
      expect(codes(format(reply, '4.290,00'))).to be_empty
      expect(codes(format(reply, '4.390,00'))).to include('unverified_amount')
    end

    it 'reads a pronoun as a product of the sentence before, at its cited price' do
      reply = 'O Sofá Bromélia tem pés de madeira, a Almofada não. Ele sai por R$ %s.'
      cited = claim('price', 'C0', 'R$ 2.100,00', product: 'Sofá Bromélia 3 lugares', amount: 2100.0)
      expect(codes(format(reply, '2.100,00'), claims: [cited])).not_to include('unverified_amount')
      expect(codes(format(reply, '640,00'), claims: [cited])).to include('unverified_amount')
    end

    it 'does not offer to be paid on delivery unless the company wrote it' do
      reply = 'Aceitamos Pix e cartão, então dá pra pagar na entrega.'
      expect(codes(reply)).to include('unverified_condition')
      expect(codes('Se dá pra pagar na entrega, a equipe confirma.')).to be_empty
      sources['F1'] = source('F1', 'faq', 'P: Como pago? R: Pix, ou cartão na entrega.')
      expect(codes(reply)).to be_empty
    end

    it 'does not count a total the model filed as a price as verified' do
      total = claim('price', 'C2', 'Quatro almofadas ficam em R$ 180,00', product: 'Almofada', amount: 180.0)
      expect(codes('Quatro almofadas ficam em R$ 180,00.', claims: [total])).to be_empty
      expect(codes('A almofada custa R$ 180,00.', claims: [total])).to include('unverified_amount')
    end
  end

  describe 'products as people call them' do
    it 'reads names without their qualifier, or by a word only they have' do
      expect(codes('A aula avulsa sai por R$ 70,00 a hora, e a almofada, R$ 45,00.')).to be_empty
      expect(codes('A poltrona sai por R$ 640,00.')).to be_empty
      expect(codes('A poltrona sai por R$ 540,00.')).to include('unverified_amount')
      expect(codes('A Bromélia sai por R$ 640,00.')).to include('unverified_amount')
    end

    it 'adds amounts the reply cited, without the full names' do
      cited = [claim('price', 'C0', 'R$ 2.100,00', product: 'Sofá Bromélia 3 lugares', amount: 2100.0),
               claim('price', 'P:delivery_info', 'entrega R$ 50,00', amount: 50.0)]
      expect(codes('Fica R$ 2.100,00 do sofá mais R$ 50,00 de entrega, totalizando R$ 2.150,00.', claims: cited)).to be_empty
      expect(codes('Fica R$ 2.100,00 do sofá mais R$ 50,00 de entrega, totalizando R$ 2.050,00.', claims: cited)).to include('unverified_amount')
    end

    it 'reads a model number with a thousands point' do
      { 'C8' => ['9.000', 1500, true], 'C9' => ['12.000', 1800, false] }.each do |id, (power, price, available)|
        name = "Climatizador Brisa #{power} BTU"
        sources[id] = source(id, 'catalog', "#{name}: R$ #{price},00", name: name, price: price.to_d, available: available)
      end
      expect(codes('O Brisa 9.000 BTU está em estoque e sai por R$ 1.500,00.')).to be_empty
      expect(codes('O Brisa 9.000 BTU sai por R$ 1.800,00.')).to include('unverified_amount')
      expect(codes('O Brisa 12.000 BTU está em estoque.')).to include('availability_mismatch')
    end

    it 'multiplies by the week' do
      reply = 'A aula avulsa custa R$ 70,00 a hora, então 2 aulas por semana em 4 semanas ficam R$ 560,00.'
      total = claim('price', 'C5', 'R$ 560,00', product: 'Aula avulsa (hora)', amount: 560.0)
      asked = 'quanto fica 2 aulas por semana em 4 semanas?'
      expect(codes(reply, customer: asked, claims: [total])).to be_empty
      expect(codes(reply.sub('560', '460'), customer: asked, claims: [total.merge(amount: 460.0)])).to include('price_mismatch', 'unverified_amount')
    end

    it 'tells apart a service whose name contains another' do
      expect(codes('Banho e escova de gato sai por R$ 90,00.')).to be_empty
      expect(codes('Banho de gato sai por R$ 90,00.')).to include('unverified_amount')
    end

    it 'follows "ela está em estoque" to the product just named' do
      expect(codes('Que bom que gostou do Sofá Bromélia 3 lugares. Ele está disponível em estoque.')).to be_empty
      expect(codes('Que bom que gostou da Poltrona Bromélia. Ela está disponível em estoque.')).to include('availability_mismatch')
    end
  end

  describe 'what the company wrote, in other words' do
    it 'accepts what comes included or not, and refuses what nobody wrote' do
      expect(codes('A poltrona não inclui capa removível.')).to be_empty
      expect(codes('O sofá inclui pés de madeira.')).to be_empty
      expect(codes('O sofá inclui luminária.')).to include('unverified_attribute')
    end

    it 'does not read "inclui" as something done, unless it is about the order' do
      expect(codes('O sofá inclui pés de madeira.')).not_to include('action_claim')
      expect(codes('Incluí as almofadas no seu pedido.')).to include('action_claim')
    end

    it 'says how many people fit when the written limit covers the customer' do
      customer = 'somos 5 pessoas'
      expect(codes('Para 5 pessoas atende bem, já que a sala é para até 8 pessoas.', customer: customer)).to be_empty
      expect(codes('Para 5 pessoas atende bem.', customer: customer)).to include('unverified_attribute')
    end

    it 'finds the source by the title, the bracketed code and the row of a spreadsheet' do
      expect(codes('Sim, atendemos Parnamirim!', claims: [claim('other', 'P:service_area', 'Região atendida: Natal e Parnamirim')])).to be_empty
      expect(codes('Atendo pela Casa Bromélia.', claims: [claim('other', '[E:name]', 'Atendo pela Casa Bromélia')])).to be_empty
      row = claim('price', 'K2', 'R$ 180,00', product: 'Impermeabilização', amount: 180.0)
      expect(codes('A impermeabilização custa R$ 180,00.', claims: [row])).to be_empty
      expect(codes('A lavagem custa R$ 180,00.', claims: [row.merge(product: 'Lavagem')])).to include('price_mismatch')
    end

    it 'takes "tem sim" for something written, not for something nobody wrote' do
      expect(codes('Tem sim, vem com capa removível.', customer: 'tem capa removível?')).to be_empty
      expect(codes('Tem sim!', customer: 'tem estacionamento?')).to include('availability_mismatch')
    end
  end

  describe 'what is left to the team' do
    it 'does not take a promise to check for something done' do
      promise = claim('payment_confirmed', '', 'para a equipe verificar o pagamento')
      expect(codes('Vou passar para a equipe verificar o pagamento.', handoff: true, claims: [promise])).to be_empty
      expect(codes('Te passo o valor certinho.')).to be_empty
      expect(codes('Tudo certo.', claims: [claim('payment_confirmed', '', 'a equipe vai enviar, pagamento confirmado')])).to include('payment_claim')
      expect(codes('Seu pagamento está certinho.')).to include('payment_claim')
    end

    it 'does not take what a text informs, or what the customer told, for an event' do
      expect(codes('A visita está informada como sem custo só para Natal.', handoff: true)).not_to include('action_claim')
      expect(codes('A condição que o gerente mencionou, a equipe confirma.')).to be_empty
      expect(codes('O gerente aprovou o desconto.')).to include('action_claim')
    end

    it 'forgets a request the customer took back' do
      expect(codes('Sim, a capa é removível.', customer: "tem desconto?\ndeixa, a capa sai?")).to be_empty
      expect(codes('Sim, a capa é removível.', customer: "a capa sai?\ntem desconto?")).to include('needs_team')
      expect(codes('Sim, claro.', customer: 'deixa reservado pra mim o sofá?')).to include('needs_team')
    end
  end

  describe 'what the customer asked and nobody wrote' do
    it 'refuses a yes without a source, however it is worded' do
      expect(codes('Tem um aplicativo ótimo, funciona sim!', customer: 'funciona pelo celular?')).to include('unverified_claim')
      expect(codes('Funciona pelo celular, pode usar tranquilo.', customer: 'funciona pelo celular?')).to include('unverified_claim')
      expect(codes('Isso eu vou confirmar com a equipe.', customer: 'funciona pelo celular?')).to be_empty
    end

    it 'accepts a yes the company wrote, or about the conversation' do
      expect(codes('Sim, tem pés de madeira.', customer: 'tem pés de madeira?')).to be_empty
      expect(codes('Lembro sim! Você falou do sofá.', customer: 'lembra de mim?')).to be_empty
    end

    it 'says what comes with a product only from a text about it' do
      sources['D'] = source('D', 'description', 'Loja de móveis. Fazemos decoração e montagem.')
      sources['K3'] = source('K3', 'document', 'Sofá Bromélia: vem com 2 rolos e capa de linho.')
      expect(codes('O Sofá Bromélia sai por R$ 2.100,00. Ele inclui decoração e montagem.')).to include('unverified_attribute')
      expect(codes('O Sofá Bromélia vem com capa de linho e montagem.')).to include('unverified_attribute')
      expect(codes('O Sofá Bromélia inclui projeto, equipe e decoração simples.')).to include('unverified_attribute')
      expect(codes('Se o Sofá Bromélia inclui montagem, a equipe confirma.')).to be_empty
      expect(codes('O Sofá Bromélia sai por R$ 2.100,00. Ele inclui rolos e capa de linho.')).to be_empty
      sources['K4'] = source('K4', 'document', 'Todos os sofás incluem montagem.')
      expect(codes('O Sofá Bromélia vem com capa de linho e montagem.')).to be_empty
    end

    it 'leaves to the team a restriction nobody wrote about' do
      sources['F1'] = source('F1', 'faq', 'P: Tem opção vegetariana? R: Sim, sem custo extra.')
      reply = 'Sem problema! Tem opção vegetariana.'
      expect(codes(reply, customer: 'minha noiva é vegana')).to include('unverified_restriction')
      expect(codes(reply, customer: 'sou alérgico a amendoim')).to include('unverified_restriction')
      expect(codes("#{reply} A equipe confirma a data.", customer: 'minha noiva é vegana')).to include('unverified_restriction')
      expect(codes('Pode ficar tranquila, a equipe confirma os ingredientes.', customer: 'sou alérgica')).to include('unverified_restriction')
      expect(codes('Essa informação eu não tenho, a equipe confirma.', customer: 'sou alérgica a amendoim')).to be_empty
      expect(codes('Tem opção vegetariana; se é vegana, a equipe confirma.', customer: 'minha noiva é vegana')).to be_empty
      expect(codes('Sim, tem opção vegetariana.', customer: 'sou vegetariano')).to be_empty
    end

    it 'does not promise when the team calls' do
      expect(codes('Claro, a equipe vai entrar em contato amanhã.', customer: 'podem me ligar amanhã?')).to include('unverified_deadline')
      expect(codes('Vou pedir para a equipe confirmar se consegue te ligar amanhã.')).to be_empty
    end
  end

  describe 'questions' do
    let(:needy) { { asks: ['need'], intent: 'x' } }

    before { state.record_turn(parsed: needy, changed: [], codes: [], customer_repeated: false) }

    it 'allows another question on the same subject and refuses the same one' do
      last = ['Qual tamanho de sofá você procura?']
      expect(codes('Certo. A sala é grande?', recent: last, asks: ['need'])).to be_empty
      expect(codes('Certo. E qual tamanho de sofá você procura?', recent: last, asks: ['need'])).to include('repeated_ask')
    end

    it 'asks the name to book, once the request is left to the team' do
      reply = 'Para a equipe confirmar o horário, qual é o seu nome?'
      expect(codes(reply, customer: 'pode ser amanhã?', asks: ['name'])).to be_empty
    end

    it 'says who it is again only when asked' do
      state.mark_introduced
      reply = 'Sou a Lia, assistente virtual da Casa Bromélia.'
      expect(codes(reply, customer: 'você é um robô?')).to be_empty
      expect(codes(reply, customer: 'quanto custa?')).to include('repeated_intro')
    end
  end
end
