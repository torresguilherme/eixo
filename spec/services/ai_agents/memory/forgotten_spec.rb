require 'rails_helper'

RSpec.describe AiAgents::Memory::Forgotten do
  let(:now) { Time.zone.parse('2026-12-23 10:00') }
  let(:facts) { AiAgents::Memory::FactSet.new }

  def forget(key, value, evidence)
    facts.apply([{ 'key' => key, 'value' => value, 'kind' => 'removed' }], evidence: evidence, now: now)
  end

  before do
    stated = [{ 'key' => 'email', 'value' => 'rui@loja.example', 'kind' => 'stated' }]
    facts.apply(stated, evidence: 'meu email é rui@loja.example', now: now - 1.day)
  end

  it 'covers the erased value in old messages and keeps no readable copy of it' do
    forget('email', nil, 'apaga meu e-mail')

    expect(facts.facts.to_json).not_to include('rui@loja')
    expect(facts.forgotten.cover('Anotei RUI@loja.example, certo?', at: now - 1.hour)).to eq("Anotei #{described_class::COVER}, certo?")
    expect(facts.forgotten.cover('Meu e-mail é ana@loja.example', at: now - 1.hour)).to eq('Meu e-mail é ana@loja.example')
  end

  it 'leaves what the customer writes later, when they say it again' do
    forget('email', nil, 'apaga meu e-mail')
    expect(facts.forgotten.cover('pode usar rui@loja.example', at: now + 1.hour)).to eq('pode usar rui@loja.example')
  end

  it 'covers a value never saved when the customer names it in the request' do
    forget('city', 'Olinda', 'esquece que eu falei Olinda')
    expect(facts.forgotten.cover('moro em Olinda', at: now - 1.hour)).to eq("moro em #{described_class::COVER}")
  end

  it 'covers every value a corrected fact had' do
    corrected = [{ 'key' => 'email', 'value' => 'rui@nova.example', 'kind' => 'corrected' }]
    facts.apply(corrected, evidence: 'o certo é rui@nova.example', now: now - 1.hour)
    forget('email', nil, 'apaga meu e-mail')
    text = facts.forgotten.cover('rui@loja.example depois rui@nova.example', at: now - 1.minute)
    expect(text).to eq("#{described_class::COVER} depois #{described_class::COVER}")
  end
end
