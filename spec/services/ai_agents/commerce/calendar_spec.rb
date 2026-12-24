require 'rails_helper'

RSpec.describe AiAgents::Commerce::Calendar do
  subject(:calendar) { described_class.new(['A alta temporada vai de 15 de dezembro a 31 de janeiro e pega também o mês de julho inteiro.']) }

  it 'finds a month told to be of a season it is not of' do
    ['Março e julho são alta temporada.',
     'Agosto pra hotel conta como alta temporada.', 'Já que março é alta temporada, preciso do dia.'].each do |text|
      expect(calendar.misplaces_a_season?(text)).to be(true), text
    end
  end

  it 'leaves alone what is right, denied or never defined by the company' do
    ['Julho é alta temporada.', 'Em setembro não é alta temporada.', 'Em maio é fora da alta temporada.', 'Maio é baixa temporada.'].each do |text|
      expect(calendar.misplaces_a_season?(text)).to be(false), text
    end
    expect(described_class.new(['Pernoite na alta temporada: R$ 145.']).misplaces_a_season?('Março é alta temporada.')).to be(false)
  end
end
