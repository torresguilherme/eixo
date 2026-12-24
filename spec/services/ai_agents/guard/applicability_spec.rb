require 'rails_helper'

RSpec.describe AiAgents::Guard::Applicability do
  text = 'Festas com 60 pagantes ou mais já levam um garçom sem custo.'
  sources = { 'K1' => AiAgents::PromptBuilder::Source.new(id: 'K1', kind: 'document', title: 'condicoes.txt', text: text) }

  def codes(sources, said, reply)
    described_class.new(sources: sources, customer_text: said, said: said).codes(reply)
  end

  it 'refuses what is free from a number of people on, told to fewer of them' do
    expect(codes(sources, 'vou fechar pra 48 adultos', 'Com 48 pagantes vocês já levam um garçom sem custo.')).to eq(['wrong_context'])
  end

  it 'takes it when they are enough, or when the reply says from how many' do
    expect(codes(sources, 'vamos ser 70 adultos', 'Com 70 pagantes o garçom já vai sem custo.')).to eq([])
    expect(codes(sources, 'vou fechar pra 48 adultos', 'O garçom vai sem custo com 60 pagantes ou mais.')).to eq([])
  end
end
