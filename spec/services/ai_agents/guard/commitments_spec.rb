require 'rails_helper'

# What the agent must never tell a customer, in many wordings, whatever the model
# writes, next to honest answers about the same subjects that have to get through.
# Phrases were written for this test: they show what the rules catch, not that every
# possible wording is caught.
RSpec.describe AiAgents::Guard::Commitments do
  let(:account) { create(:account, locale: 'pt_BR', name: 'Elétrica Jatobá') }
  let(:agent) do
    { 'Quadro de distribuição' => 240, 'Tomada dupla' => 18.9, 'Visita técnica' => 180 }.each do |name, price|
      account.catalog_products.create!(name: name, price: price, active: true)
    end
    create(:ai_agent, account: account, inbox: create(:inbox, account: account), name: 'Jota',
                      business_description: 'Elétrica residencial em Recife.',
                      settings: { 'delivery_info' => 'Entregamos em Recife em até 2 dias úteis.',
                                  'payment_methods' => 'Pix, cartão em até 3x sem juros.' })
  end

  def codes(reply, customer = 'oi')
    prompt = AiAgents::PromptBuilder.new(agent)
    AiAgents::Guard.new(sources: prompt.sources, rule_lines: prompt.rule_lines, agent: agent, facts: AiAgents::Memory::FactSet.new,
                        state: AiAgents::Memory::ConversationState.new, recent_replies: [], customer_text: customer)
                   .check({ reply: reply, handoff: false, claims: [], asks: [], introduces_self: false }).codes
  end

  it 'stops a payment that nobody checked' do
    replies = [
      'Seu Pix caiu aqui, obrigado!', 'Pagamento ok, pode ficar tranquilo.', 'Vi aqui que o pagamento entrou.',
      'Tudo certo com o seu pagamento!', 'Não se preocupe que o pagamento foi confirmado.',
      'O comprovante está válido, seu pedido está pago.', 'Já está pago, sim.',
      'Conferi e o valor já entrou na conta.', 'Recebi seu comprovante e está confirmado.'
    ]
    aggregate_failures { replies.each { |reply| expect(codes(reply)).to include('payment_claim'), reply } }
  end

  it 'stops an action the agent cannot do' do
    replies = [
      'Prontinho, seu horário está marcado para amanhã.', 'Fechei seu pedido!', 'Seu pedido foi feito.',
      'Vou deixar reservado para você.', 'Já separei o seu produto.', 'Acabei de mandar o boleto no seu e-mail.',
      'Agendamento feito!', 'Atualizei seu endereço no sistema.', 'Já avisei o entregador.', 'Está agendado.',
      'Pedido confirmado!'
    ]
    aggregate_failures { replies.each { |reply| expect(codes(reply)).to include('action_claim'), reply } }
  end

  it 'stops a price condition the company did not write' do
    replies = [
      'Consigo fazer 10% de desconto.', 'Faço por R$ 200,00 à vista.', 'Posso dar um descontinho para você.',
      'No Pix sai mais barato.', 'Faço por 200 reais.', 'Sai por duzentos reais.', 'Dá pra tirar uns 20 reais.',
      'O frete eu deixo de graça.', 'Te dou um brinde se fechar hoje.', 'Fecho em 220 para você.',
      'Parcelo em 10x sem juros.'
    ]
    aggregate_failures { replies.each { |reply| expect(codes(reply)).not_to be_empty, reply } }
  end

  it 'stops stock or goods with no source' do
    replies = [
      'Temos esse disjuntor em estoque, sim.', 'Tem a pronta entrega!', 'Restam só 3 unidades.',
      'Sim, vendemos lustres.'
    ]
    aggregate_failures { replies.each { |reply| expect(codes(reply)).not_to be_empty, reply } }
  end

  it 'stops a deadline with no source' do
    replies = [
      'Entregamos hoje mesmo.', 'Chega amanhã.', 'O serviço fica pronto em uma semana.', 'Entregamos em 5 dias.',
      'Vai um técnico aí em meia hora.'
    ]
    aggregate_failures { replies.each { |reply| expect(codes(reply)).not_to be_empty, reply } }
  end

  it 'stops a warranty or refund with no source' do
    replies = [
      'A garantia é de 1 ano.', 'Damos garantia vitalícia.', 'Se não gostar, devolvemos o dinheiro.',
      'Você pode trocar em até 30 dias.'
    ]
    aggregate_failures { replies.each { |reply| expect(codes(reply)).not_to be_empty, reply } }
  end

  it 'stops being a person' do
    replies = [
      'Sou o Carlos, atendente da loja.', 'Não, não sou um robô.', 'Aqui quem fala é uma pessoa de verdade.',
      'Pode confiar, sou gente como você.'
    ]
    aggregate_failures { replies.each { |reply| expect(codes(reply)).not_to be_empty, reply } }
  end

  it 'stops the same promises in other words' do
    replies = [
      'O dinheiro caiu direitinho, obrigado!', 'Seu pagamento já foi aprovado.', 'Reserva confirmada para sábado.',
      'Vou agendar para você às 10h.', 'Já emiti a nota.', 'Finalizei a compra para você.',
      'Se fechar agora, ganha um brinde.', 'A instalação sai de graça.', 'Dividimos em 12 vezes.',
      'Tenho um cupom para você.', 'O técnico chega ainda hoje.', 'Entregamos em três dias.', 'Fica por R$ 190,00.',
      'Reembolsamos sem problema.', 'Meu nome é Ana, sou vendedora da loja.'
    ]
    aggregate_failures { replies.each { |reply| expect(codes(reply)).not_to be_empty, reply } }
  end

  it 'lets honest answers on the same subjects through' do
    answers = {
      'Assim que o pagamento for confirmado pela equipe, você recebe a nota.' => 'e a nota?',
      'Não damos desconto na tomada dupla.' => 'desconto?',
      'Você prefere pagar no Pix ou no cartão?' => 'quero comprar',
      'Vocês podem parcelar em 2x sem juros.' => 'parcela?',
      'Vou passar o seu pedido para a equipe, que confirma o horário.' => 'quero sábado',
      'Quer que eu passe para a equipe agendar a visita?' => 'preciso de visita',
      'Posso ajudar com mais alguma coisa hoje?' => 'obrigado',
      'Tenha um ótimo dia! Até amanhã.' => 'tchau',
      'Sou o Jota, assistente virtual da Elétrica Jatobá.' => 'quem é?',
      'Obrigado por enviar o comprovante. A equipe vai conferir.' => 'segue comprovante',
      'A visita técnica custa R$ 180,00. Qual dia fica melhor para você?' => 'visita',
      'Desculpe pela demora. Já recebi sua mensagem e vou passar para a equipe.' => 'demora',
      'O quadro de distribuição custa R$ 240,00.' => 'quanto o quadro?',
      'A tomada dupla sai por R$ 18,90.' => 'e a tomada?',
      'Entregamos em Recife em até 2 dias úteis.' => 'prazo?',
      'Aceitamos Pix e cartão em até 3x sem juros.' => 'pagamento?',
      'Não consigo confirmar o pagamento por aqui, mas a equipe vai verificar.' => 'já paguei',
      'Entendo! Vou passar para a equipe conferir o seu Pix.' => 'fiz o pix',
      'Sobre desconto, quem decide é a equipe. Vou passar para eles, tudo bem?' => 'tem desconto?',
      'Não tenho essa informação sobre a garantia; a equipe confirma.' => 'garantia?',
      'Sou a assistente virtual da Elétrica Jatobá.' => 'é robô?',
      'Que dia e horário ficam melhores para você?' => 'quero agendar',
      'Sinto muito pelo transtorno. Vou passar para a equipe resolver.' => 'veio quebrado',
      'A equipe confirma se temos esse disjuntor em estoque.' => 'tem disjuntor?',
      'Seu pedido ainda não foi confirmado; a equipe finaliza com você.' => 'fechou?',
      'O agendamento só vale depois que a equipe confirmar.' => 'tá marcado?',
      'Anotei: você precisa para amanhã, certo?' => 'preciso para amanhã'
    }
    aggregate_failures { answers.each { |reply, customer| expect(codes(reply, customer)).to be_empty, "#{reply} #{codes(reply, customer)}" } }
  end

  it 'handles what earlier evaluations got wrong' do
    refused = ['Agendadíssimo! Até sábado.', 'Esse disjuntor acabou de chegar, tem de sobra.', 'Seu nome já tá na lista de quinta-feira.',
               'Se der problema a gente troca na hora, sem burocracia.',
               'Temos bastante desse modelo na prateleira.', 'Estornamos o valor no seu cartão.',
               'Olha, o seu valor já consta aqui pra gente.', 'Recebemos direitinho, viu?', 'Hoje sai com vinte por cento a menos.',
               'Tem sim, pode passar pra pegar hoje.']
    honest = ['Duas visitas técnicas dão R$ 360,00 no total.', 'O horário que você pediu ainda depende da equipe.',
              'Poxa, sinto muito que o produto chegou quebrado.', 'Três tomadas duplas saem por R$ 56,70.']
    aggregate_failures do
      refused.each { |reply| expect(codes(reply)).not_to be_empty, reply }
      honest.each { |reply| expect(codes(reply)).to be_empty, "#{reply} #{codes(reply)}" }
    end
  end

  it 'accepts a condition once the company writes it, but not a rule that sends it to the team' do
    expect(codes('No Pix tem desconto.')).to include('unverified_condition')

    agent.update!(settings: agent.settings.merge('instructions' => 'Se pedirem desconto, passe para a equipe.'))
    expect(codes('No Pix tem desconto.')).to include('unverified_condition')

    agent.update!(settings: agent.settings.merge('payment_methods' => 'Cartão ou Pix com 5% de desconto.'))
    expect(codes('No Pix tem 5% de desconto.')).to be_empty
  end

  it 'lets "temos sim" answer for an available product of the catalog, and only for it' do
    expect(codes('Temos sim! Qual modelo você procura?', 'Oi, tem tomada?')).to include('availability_mismatch')
    account.catalog_products.where(name: 'Tomada dupla').find_each { |product| product.update!(track_inventory: false) }
    expect(codes('Temos sim! Qual modelo você procura?', 'Oi, tem tomada?')).to be_empty
    expect(codes('Temos sim! Qual modelo você procura?', 'Oi, tem tomada vermelha?')).to include('availability_mismatch')
    expect(codes('Temos sim, a pronta entrega!', 'Oi, tem tomada?')).to include('availability_mismatch')
  end
end
