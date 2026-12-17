require 'rails_helper'

RSpec.describe AiAgents::ResponseParser do
  def parse(content)
    described_class.parse(content)
  end

  it 'reads a complete answer and drops list entries it does not know' do
    parsed = parse(FakeAiProvider.answer(reply: 'Oi', facts: [{ key: 'name', value: 'Ana', kind: 'stated' },
                                                              { key: 'senha', value: 'x', kind: 'stated' }],
                                         claims: [{ type: 'price', source: '[C1]', product: 'Bolo', amount: '80,00', value: 'R$ 80' },
                                                  { type: 'invented', source: 'X' }], asks: %w[name cpf]))

    expect(parsed).to include(reply: 'Oi', handoff: false, asks: ['name'])
    expect(parsed[:facts]).to eq([{ 'key' => 'name', 'value' => 'Ana', 'kind' => 'stated' }])
    expect(parsed[:claims]).to eq([{ type: 'price', source: 'C1', product: 'Bolo', amount: BigDecimal(80), value: 'R$ 80' }])
  end

  it 'accepts an answer wrapped in a code fence' do
    expect(parse("```json\n#{FakeAiProvider.answer(reply: 'Oi')}\n```")).to include(reply: 'Oi')
  end

  it 'rejects plain text, a missing handoff, a non-boolean handoff and an empty reply' do
    expect(parse('Olá, tudo bem?')).to be_nil
    expect(parse('{"reply": "Oi"}')).to be_nil
    expect(parse('{"reply": "Oi", "handoff": "talvez"}')).to be_nil
    expect(parse('{"reply": "", "handoff": false}')).to be_nil
    expect(parse('[1, 2]')).to be_nil
  end

  it 'accepts an empty reply on a handover' do
    expect(parse('{"reply": "", "handoff": true}')).to include(handoff: true, reply: '')
  end
end
