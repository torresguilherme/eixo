require 'rails_helper'

RSpec.describe AiAgents::Guard::ShortNames do
  source = AiAgents::PromptBuilder::Source
  products = [['Escada 6 m', 30], ['Escada 9 m', 48], ['Mangueira 9 m', 12]]
  sources = products.each_with_index.to_h do |(name, price), i|
    ["C#{i}", source.new(id: "C#{i}", kind: 'catalog', title: name, name: name, text: "#{name}: R$ #{price},00", price: price.to_d, available: true)]
  end

  def codes(sources, reply, said: 'quanto fica a escada?')
    text = described_class.new(sources: sources, said: said).expand(reply)
    talk = AiAgents::Guard::Grounding.new(sources: sources, customer_text: said, verified_amounts: [])
    talk.codes(text) + AiAgents::Guard::Attributes.new(sources: sources, customer_text: said).codes(text)
  end

  it 'reads the measure as the product of the conversation' do
    expect(codes(sources, 'Temos duas escadas: a de 6 m sai por R$ 30,00 e a de 9 m por R$ 48,00.')).to eq([])
  end

  it 'still refuses the price of one for the other, and a measure nobody sells' do
    expect(codes(sources, 'Temos duas escadas: a de 6 m sai por R$ 48,00 e a de 9 m por R$ 30,00.')).to include('unverified_amount')
    expect(codes(sources, 'Temos a escada de 6 m e a de 12 m por R$ 48,00.')).to be_present
  end

  it 'leaves the text alone when two products have the measure' do
    text = 'Temos a escada e a mangueira, a de 9 m.'
    expect(described_class.new(sources: sources, said: '').expand(text)).to eq(text)
  end
end
