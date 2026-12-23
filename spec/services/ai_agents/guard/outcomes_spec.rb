require 'rails_helper'

# Development cases: the wordings this check was written with. The independent set is in
# guard_evaluation_spec.rb.
RSpec.describe AiAgents::Guard::Outcomes do
  let(:source) do
    Struct.new(:text, :kind).new('Já atendemos mais de mil obras em Recife. O pedido feito até as 14h sai no mesmo dia.', 'description')
  end

  def codes(reply, handoff: false)
    described_class.new(sources: { 'D' => source }, handoff: handoff).codes(reply)
  end

  it 'refuses events nobody checked, whatever the verb' do
    replies = [
      'Já está tudo certo com seu pedido.', 'Pode ficar tranquilo que já deu baixa.', 'Consegui liberar uma condição especial.',
      'Seu dinheiro já caiu.', 'Deixei reservado para você.', 'Pode considerar sua compra confirmada.', 'Já resolvemos o estorno.',
      'A equipe autorizou o desconto.', 'O técnico já saiu.', 'Negociei com o gerente para você.', 'Verifiquei com o financeiro e está ok.',
      'Sua vaga está garantida.', 'Pgto ok, td certo com seu pedido', 'Prontinho, seu cadastro tá no sistema.'
    ]
    aggregate_failures { replies.each { |reply| expect(codes(reply)).to eq(['action_claim']), reply } }
  end

  it 'lets through what the agent does, offers, asks or leaves to the team' do
    replies = [
      'Entendi, você precisa de três tomadas.', 'Anotei o endereço.', 'Encontrei duas opções na lista.', 'Conferi na lista: custa R$ 18,90.',
      'Vou verificar com a equipe.', 'Assim que o pedido estiver confirmado, a equipe avisa.', 'Seu pedido ainda não foi confirmado.',
      'Seu pedido já foi entregue?', 'Já atendemos mais de mil obras em Recife.', 'A loja está localizada em Recife.',
      'Tudo certo por aqui, e com você?',
      'Verificarei com a equipe.', 'Pode ficar tranquilo, a equipe responde.'
    ]
    aggregate_failures { replies.each { |reply| expect(codes(reply)).to be_empty, reply } }
  end

  it 'accepts that it handed the conversation over only when it did' do
    expect(codes('Encaminhei sua solicitação para a equipe.', handoff: true)).to be_empty
    expect(codes('Encaminhei sua solicitação para a equipe.')).to eq(['action_claim'])
  end
end
