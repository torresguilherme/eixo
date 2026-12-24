require 'rails_helper'

RSpec.describe AiAgents::Commerce::Contradictions do
  def line(item, price, quantity)
    value = AiAgents::Commerce::Values::Value.new(code: 'v1', kind: :price, amount: price.to_d, clause: item, line: item)
    AiAgents::Commerce::Line.new(item: item, price: value, quantity: quantity.to_d, times: 1.to_d, adjust: [], floor: nil)
  end

  def any?(text, *lines)
    described_class.new([Struct.new(:lines, :total).new(lines, lines.sum(&:total))]).any?(text)
  end

  it 'refuses a fee called free beside a total that charges it' do
    lines = [line('Andaime', 7.5, 45), line('Transporte em Anápolis', 50, 1)]
    expect(any?('Fica em R$ 387,50. O transporte sai grátis porque passa de R$ 600.', *lines)).to be(true)
    expect(any?('Fica em R$ 387,50. O transporte só é grátis a partir de R$ 600.', *lines)).to be(false)
    expect(any?('Fica em R$ 337,50, e o transporte sai grátis.', lines.first)).to be(false)
  end

  it 'refuses the amount of several given as the price of each' do
    lines = [line('Sunset tour (adult)', 100, 2), line('Taxa de embarque', 6, 2)]
    expect(any?('Two adults come to R$ 212,00, that is R$ 12,00 per adult.', *lines)).to be(true)
    expect(any?('São R$ 100,00 por adulto e R$ 6,00 por pessoa: R$ 212,00.', *lines)).to be(false)
  end

  it 'refuses the full price told as the one with the discount' do
    lines = [line('Muda de jabuticabeira', 180, 2)]
    expect(any?('As 2 jabuticabeiras com o desconto de paisagista saem por R$ 360,00.', *lines)).to be(true)
    expect(any?('As 2 jabuticabeiras saem por R$ 360,00, sem o desconto.', *lines)).to be(false)
  end

  it 'knows the delivery by any of its names' do
    lines = [line('Tenda', 220, 2), line('Entrega em Sobral', 40, 1)]
    expect(any?('Fica em R$ 480,00. O frete sai grátis porque os itens passam de R$ 500.', *lines)).to be(true)
    expect(any?('Fica em R$ 480,00, com o desconto de 3 a 5 tendas.', *lines)).to be(false)
  end

  it 'refuses a total beside parts that are not the ones in it' do
    lines = [line('Plano noturno', 210, 1), line('Kit de boas-vindas', 45, 1)]
    expect(any?('É o plano de R$ 160,00 mais o kit de R$ 45,00, totalizando R$ 255,00.', *lines)).to be(true)
    expect(any?('É o plano de R$ 210,00 mais o kit de R$ 45,00, totalizando R$ 255,00.', *lines)).to be(false)
  end
end
