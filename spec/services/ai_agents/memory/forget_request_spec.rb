require 'rails_helper'

RSpec.describe AiAgents::Memory::ForgetRequest do
  let(:facts) { AiAgents::Memory::FactSet.new }

  def forgotten_after(request, earlier)
    facts.forget_requested(described_class.new(request, earlier: earlier))
    facts.forgotten
  end

  it 'covers a phone however it is typed later, and keeps no readable copy' do
    forgotten = forgotten_after('pode apagar meu número daí?', ['me liga no 85 97777-1234'])

    expect(forgotten.cover('Seu número é (85) 97777 1234.')).not_to match(/7777|1234/)
    # The fingerprint is random hexadecimal, which may have these digits by chance.
    expect(facts.facts.to_json.gsub(/"digest":"\h{64}"/, '')).not_to match(/7777|1234/)
    expect(facts.requested_keys).to eq([AiAgents::Memory::FactSet::OTHER_DATA])
  end

  it 'covers an address, a document and a measure' do
    earlier = ['moro na Rua das Acácias, 45', 'cpf 111.444.777-35', 'o vão tem 92 cm']
    forgotten = forgotten_after('exclui todos os meus dados', earlier)

    expect(earlier.map { |text| forgotten.cover(text) }.join).not_to match(/Acácias|444|92/)
  end

  it 'covers each part of a name' do
    forgotten = forgotten_after('esquece meu nome', ['me chamo Vera Prado'])
    expect(forgotten.cover('Claro, Vera!')).not_to include('Vera')
  end

  it 'erases the saved fact too' do
    facts.apply([{ 'key' => 'email', 'value' => 'vera@casa.example', 'kind' => 'stated' }], evidence: 'vera@casa.example')
    forgotten_after('remove meu e-mail por favor', ['vera@casa.example'])
    expect(facts.facts['email']).to include('status' => 'removed')
    expect(facts.facts['email']).not_to include('value')
  end

  it 'does not take other requests for one of these' do
    others = ['quero tirar uma dúvida sobre o tamanho?', 'errei meu telefone, o certo é outro', 'vocês removem a tinta velha?',
              'esqueci de perguntar o preço']
    others.each do |text|
      facts.forget_requested(described_class.new(text, earlier: ['85 97777-1234', 'me chamo Vera']))
    end
    expect(facts.forgotten).not_to be_any
  end
end
