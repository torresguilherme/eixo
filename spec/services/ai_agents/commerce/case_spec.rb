require 'rails_helper'

# Stage A: what the customer said, in their own words.
RSpec.describe AiAgents::Commerce::Case do
  def read(*messages, **extra)
    described_class.new(text: messages.last, said: messages.join("\n"), **extra)
  end

  {
    '60 kits' => 60, 'sessenta kits' => 60, '1.200 folhas' => 1200, 'uma dúzia' => 12, 'eu e meu marido' => 2, '3 semanas, 2 vezes por semana' => 6,
    '2 adultos e 3 crianças' => 5, '9 dias' => 2
  }.each do |text, number|
    it "gets to #{number} from \"#{text}\"" do
      expect(read(text).quantity?(number.to_d)).to be(true)
    end
  end

  it 'does not get to a number the customer never gave' do
    expect(read('quero 60 kits').quantity?(80.to_d)).to be(false)
    expect(read('quero uns kits').quantity?(12.to_d)).to be(false)
  end

  it 'does not take a price, a time or a date for a quantity' do
    expect(read('vi por R$ 50 no site, posso ir às 15:30 do dia 12/08?').numbers).not_to include(50, 15, 30, 8)
  end

  it 'takes the latest quantity of an item when the customer corrects it' do
    expect(read('quero 30 crachás', 'na verdade são 45 crachás').counted(%w[crach])).to eq([45])
  end

  it 'reads the dates, the days and the city, and the memory when there is no city' do
    expect(read('de 10 a 12 de agosto').dates).not_to be_empty
    expect(read('sábado de manhã').weekdays).to eq([6])
    expect(read('quanto é a entrega?', city: 'Joinville').places).to eq(['joinville'])
    expect(read('5 dias').days).to eq(5)
    expect(read('2 vezes por semana').days).to be_nil
  end

  it 'leaves out the day of departure of a stay' do
    expect(read('de domingo a sexta em maio, 5 noites').weekdays.size).to eq(5)
    expect(read('de domingo a sexta em maio, 6 noites').weekdays.size).to eq(6)
    expect(read('de segunda a sexta, todo dia').weekdays.size).to eq(5)
  end

  it 'takes a number alone after a correction for the only thing counted so far' do
    stems = AiAgents::TextMatch.stems('adesivos')
    expect(read('150 adesivos redondos', 'na verdade 500. quanto dá?').counted(stems)).to eq([500])
    expect(read('150 adesivos e 20 banners', 'na verdade 500. quanto dá?').counted(stems)).to eq([150])
    expect(read('150 adesivos redondos', 'na verdade 20 banners').counted(stems)).to eq([150])
  end
end
