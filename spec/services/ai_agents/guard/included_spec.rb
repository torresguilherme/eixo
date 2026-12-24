require 'rails_helper'

RSpec.describe AiAgents::Guard::Included do
  source = AiAgents::PromptBuilder::Source
  sources = {
    'C1' => source.new(id: 'C1', kind: 'catalog', title: 'Garçom (por evento)', name: 'Garçom (por evento)', price: 180.to_d, available: true,
                       text: 'Garçom (por evento): R$ 180,00'),
    'K1' => source.new(id: 'K1', kind: 'document', title: 'condicoes.txt', text: 'Festas com 60 pagantes ou mais já levam um garçom sem custo.')
  }

  def codes(sources, reply, charged: [])
    AiAgents::Guard::Attributes.new(sources: sources, customer_text: 'somos 60 adultos, quanto fica?', charged: charged).codes(reply)
  end

  it 'reads a fee inside a total as part of the calculation' do
    charged = ['Passeio das Ilhas (adulto)', 'Taxa de embarque']
    expect(codes({}, 'O total fica em R$ 756,00, com a taxa incluída.', charged: charged)).to eq([])
    expect(codes({}, 'O frete não está incluído nesse valor.', charged: charged)).to eq([])
  end

  it 'refuses a fee the calculation does not have, or the other way around' do
    charged = ['Passeio das Ilhas (adulto)']
    expect(codes({}, 'O total fica em R$ 720,00, com a taxa incluída.', charged: charged)).to eq(['unverified_attribute'])
    expect(codes({}, 'A taxa não está incluída.', charged: ['Taxa de embarque'])).to eq(['unverified_attribute'])
    expect(codes({}, 'O frete já está incluído.')).to eq(['unverified_attribute'])
  end

  it 'takes what the company gives for included, and only that' do
    expect(codes(sources, 'Com 60 pagantes, o garçom já vai incluso.')).to eq([])
    expect(codes(sources, 'Com 48 pagantes, o garçom já vai incluso.')).to eq(['unverified_attribute'])
    expect(codes(sources.except('K1'), 'Com 60 pagantes, o garçom já vai incluso.')).to eq(['unverified_attribute'])
  end
end
