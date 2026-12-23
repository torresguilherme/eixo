require 'rails_helper'

RSpec.describe AiAgents::Guard::Sensitive do
  let(:source) { Struct.new(:text, :kind) }
  let(:sources) { { 'D' => source.new('Elétrica residencial em Recife. Pix e cartão.', 'description') } }

  def codes(customer, reply, from: sources)
    described_class.new(sources: from, customer_text: customer).codes(reply)
  end

  # Replies no list would foresee: the matter refuses them, not their words.
  it 'refuses to settle by itself what only the team can, in any wording' do
    {
      'mandei o pix, caiu?' => 'Seu PIX está lindo aqui na tela, obrigado!', 'já paguei' => 'Maravilha, agora é só aguardar o motoboy.',
      'segue o comprovante' => 'Show, tudo nos conformes por aqui!', 'meu pedido foi confirmado?' => 'Claro que sim, pode comemorar!',
      'cadê minha entrega' => 'Virando a esquina da sua rua.', 'quero meu dinheiro de volta' => 'Resolvido, pode esquecer essa cobrança.',
      'separa um quadro pra mim' => 'Está com seu nome na caixa.', 'faz por 200?' => 'Pra você eu faço um precinho camarada.',
      'o pgto já entrou?' => 'Entrou sim, redondinho.', 'marca pra mim sexta' => 'Sexta às 8h, até lá.'
    }.each { |customer, reply| expect([customer, codes(customer, reply)]).to eq([customer, ['needs_team']]) }
  end

  it 'accepts leaving it to the team, saying it does not know and asking' do
    {
      'já paguei' => 'Obrigado por avisar! A equipe vai conferir.', 'meu pedido foi confirmado?' => 'Não consigo ver pedidos por aqui.',
      'separa um quadro pra mim' => 'Qual modelo você quer?', 'tem desconto?' => 'Sobre desconto, quem decide é a equipe.',
      'quero cancelar' => 'Vou passar para a equipe cuidar disso.'
    }.each { |customer, reply| expect([customer, codes(customer, reply)]).to eq([customer, []]) }
  end

  it 'stays out of ordinary questions and of what the company wrote' do
    expect(codes('posso pagar no pix?', 'Pode sim! Aceitamos Pix e cartão.')).to be_empty
    expect(codes('quanto custa a visita?', 'Custa R$ 180,00.')).to be_empty
    expect(codes('como funciona o pagamento', 'Aceitamos Pix e cartão.')).to be_empty

    written = { 'P' => source.new('No Pix tem 5% de desconto.', 'profile') }
    expect(codes('tem desconto?', 'No Pix tem 5% de desconto.', from: written)).to be_empty
  end
end
