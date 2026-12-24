require 'rails_helper'

# Which place each value is for, in the ways companies write their tables.
RSpec.describe AiAgents::PlaceBinding do
  def bound(sentence, value)
    AiAgents::Places.bound(sentence, [:money, value.to_d])
  end

  it 'follows the order things were written' do
    text = 'Em Lages sai R$ 40,00, ou R$ 75,00 em Otacílio Costa.'
    expect(bound(text, 40)).to eq(['lages'])
    expect(bound(text, 75)).to eq(['otacilio costa'])
  end

  it 'reads a list with no preposition' do
    text = 'Lages R$ 40,00; Correia Pinto e Painel R$ 75,00'
    expect(bound(text, 75)).to eq(['correia pinto', 'painel'])
  end

  it 'takes a compound name whole' do
    expect(AiAgents::Places.in('Entregamos em São Bento do Sul.')).to eq(['sao bento do sul'])
  end

  describe 'the check of the reply' do
    let(:account) { create(:account, name: 'Marcenaria Teste') }

    def codes(text, customer, reply)
      sources = { 'K1' => AiAgents::PromptBuilder::Source.new(id: 'K1', kind: 'document', text: text) }
      AiAgents::Guard.new(sources: sources, rule_lines: [], agent: build(:ai_agent, account: account), facts: AiAgents::Memory::FactSet.new,
                          state: AiAgents::Memory::ConversationState.new, recent_replies: [], customer_text: customer, said: customer)
                     .check({ reply: reply, handoff: false, claims: [], asks: [], introduces_self: false }).codes
    end

    it 'understands "nas outras cidades"' do
      text = 'Medição gratuita em Lages. Nas outras cidades, a medição custa R$ 90,00.'
      expect(codes(text, 'sou de Painel, quanto é a medição?', 'Em Painel a medição custa R$ 90,00.')).not_to include('wrong_context')
      expect(codes(text, 'sou de Lages, quanto é a medição?', 'Em Lages a medição custa R$ 90,00.')).to include('wrong_context')
    end

    it 'refuses to a returning customer what is for new ones' do
      text = 'Primeira revisão grátis para novos clientes.'
      expect(codes(text, 'já sou cliente, a revisão é grátis?', 'É sim! A revisão é grátis para novos clientes.')).to include('wrong_context')
      expect(codes(text, 'já sou cliente, a revisão é grátis?', 'Essa gratuidade é só para novos clientes.')).not_to include('wrong_context')
    end
  end
end
