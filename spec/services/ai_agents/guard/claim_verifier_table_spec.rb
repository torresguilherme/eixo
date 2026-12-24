require 'rails_helper'

# A statement in a sentence, checked against a row of a table of the company.
RSpec.describe AiAgents::Guard::ClaimVerifier do
  def codes(value)
    row = 'linha 4, Passeio: Mergulho Livre | Horário: 8h | Duração: 5 horas'
    source = AiAgents::PromptBuilder::Source.new(id: 'K2', kind: 'document', title: 'saidas.csv', text: row)
    described_class.new({ 'K2' => source }).verify([{ type: 'hours', source: 'K2', product: 'Mergulho Livre', amount: nil, value: value }]).first
  end

  it 'reads the headers of the columns as the words of a sentence' do
    expect(codes('sai às 8h e dura 5 horas')).to eq([])
    expect(codes('sai às 9h e dura 5 horas')).to eq(['unverified_claim'])
  end
end
