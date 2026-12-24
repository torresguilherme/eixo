require 'rails_helper'

RSpec.describe AiAgents::Commerce::Instalments do
  def allow?(total, parts, *texts)
    described_class.new(texts).allow?(total.to_d, parts)
  end

  it 'keeps the least the company accepts in each part' do
    written = 'Sim, em até 6x sem juros, desde que cada parcela seja de pelo menos R$ 80.'
    expect(allow?(480, 6, written)).to be(true)
    expect(allow?(400, 6, written)).to be(false)
    expect(allow?(400, 5, 'Cartão em até 6x sem juros.', written)).to be(true)
    expect(allow?(300, 5, 'Cartão em até 6x sem juros.', written)).to be(false)
  end

  it 'keeps the total from which the company divides, and in how many' do
    written = 'Em até 5x sem juros no cartão quando o total passa de R$ 500. Abaixo disso é à vista.'
    expect(allow?(501, 5, written)).to be(true)
    expect(allow?(420, 3, written)).to be(false)
    expect(allow?(900, 7, written)).to be(false)
    expect(allow?(900, 2, 'Pix e dinheiro.')).to be(false)
  end
end
