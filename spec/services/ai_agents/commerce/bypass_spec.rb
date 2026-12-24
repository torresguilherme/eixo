require 'rails_helper'

# A total the model writes by itself, with no calculation asked for.
RSpec.describe AiAgents::Commerce::Bypass do
  source = AiAgents::PromptBuilder::Source
  sources = [
    source.new(id: 'C1', kind: 'catalog', title: 'Cadeira', name: 'Cadeira', text: 'Cadeira: R$ 28,00', price: 28.to_d),
    source.new(id: 'C2', kind: 'catalog', title: 'Mesa redonda', name: 'Mesa redonda', text: 'Mesa redonda: R$ 140,00', price: 140.to_d),
    source.new(id: 'C3', kind: 'catalog', title: 'Aulas', name: 'Pacote com 8 aulas', text: 'Pacote com 8 aulas: R$ 440,00', price: 440.to_d),
    source.new(id: 'C4', kind: 'catalog', title: 'Quarto (diária)', name: 'Quarto (diária)', text: 'Quarto (diária): R$ 110,00', price: 110.to_d),
    source.new(id: 'P:payment_methods', kind: 'profile', title: 'Formas de pagamento', text: 'Pix ou cartão em até 4x sem juros.')
  ].index_by(&:id)

  let(:company) { sources.dup }

  def settle(said, reply, last_reply: '')
    values = AiAgents::Commerce::Values.new(company)
    kase = AiAgents::Commerce::Case.new(text: said.split("\n").last, said: said)
    AiAgents::Commerce::Settlement.new([], values: values, kase: kase, reply: reply, last_reply: last_reply)
  end

  {
    'a listed price' => ['quanto custa a cadeira?', 'A cadeira custa R$ 28,00.'],
    'the price of each of many' => ['quero 6 cadeiras, quanto é cada?', 'Cada cadeira sai por R$ 28,00.'],
    'instalments of a listed price' => ['quanto fica a mesa em 4x?', 'A mesa redonda sai em 4x de R$ 35,00 sem juros.'],
    'each of a package' => ['quanto custa o pacote com 8 aulas?', 'O pacote com 8 aulas é R$ 440,00, ou R$ 55,00 cada aula.'],
    'the package the customer counted' => ['8 aulas, quanto fica?', 'As 8 aulas ficam em R$ 440,00 no pacote.'],
    'the difference of two prices' => [
      'qual a diferença da mesa para a cadeira?', 'A mesa custa R$ 140,00 e a cadeira R$ 28,00: diferença de R$ 112,00.'
    ],
    'an amount the customer offered' => ['faz a mesa por R$ 100,00?', 'Não consigo fazer por R$ 100,00; a mesa redonda custa R$ 140,00.'],
    'a right total, found again by EIXO' => ['6 cadeiras, quanto fica?', 'As 6 cadeiras ficam em R$ 168,00.'],
    'a right total of two things' => [
      '6 cadeiras e a mesa redonda, qual o total?', '6 cadeiras dão R$ 168,00 e a mesa redonda R$ 140,00: total de R$ 308,00.'
    ]
  }.each do |name, (said, reply)|
    it "lets #{name} go" do
      expect(settle(said, reply).codes(reply)).to eq([])
    end
  end

  {
    'a wrong total' => ['6 cadeiras, quanto fica?', 'As 6 cadeiras ficam em R$ 158,00.'],
    'a price from nowhere' => ['quanto custa a cadeira?', 'A cadeira custa R$ 25,00.'],
    'the price of one as the total' => ['4 diárias no quarto, quanto fica?', 'Fica em R$ 110,00.'],
    'a total that leaves something out' => ['6 cadeiras e 2 mesas redondas, qual o total?', 'O total é R$ 168,00.'],
    'a right sum of the wrong quantity' => ['6 cadeiras, quanto fica?', 'As cadeiras ficam em R$ 196,00.'],
    'instalments that do not add up' => ['quanto fica a mesa em 4x?', 'A mesa redonda sai em 4x de R$ 30,00.']
  }.each do |name, (said, reply)|
    it "refuses #{name}" do
      expect(settle(said, reply).codes(reply)).to include('uncalculated_total')
    end
  end

  it 'keeps the corrected quantity and period of the customer' do
    expect(settle("quero 6 cadeiras\nna verdade são 9 cadeiras, quanto fica?", 'Ficam em R$ 168,00.').codes('Ficam em R$ 168,00.')).to be_present
    kase = ->(said) { AiAgents::Commerce::Case.new(text: said.split("\n").last, said: said) }
    expect(kase.call("são 3 dias\nminto, vou precisar de uma semana").days).to eq(7)
    expect(kase.call('duas dúzias de cadeiras').numbers).to include(24)
  end

  describe AiAgents::Commerce::Need do
    {
      'quanto custa a cadeira?' => [%i[price], false], '6 cadeiras' => [%i[quantity], true],
      'a cadeira e a mesa redonda, qual o total?' => [%i[items], true], '4 diárias no quarto' => [%i[duration], true],
      'tem desconto na mesa?' => [%i[discount], false], 'cobram frete?' => [%i[freight], false], 'tem taxa de matrícula?' => [%i[fee], false],
      'na verdade são 9 cadeiras' => [%i[quantity correction], true], 'vocês abrem sábado?' => [%i[condition], false]
    }.each do |said, (kinds, calculation)|
      it "reads #{said.inspect}" do
        kase = AiAgents::Commerce::Case.new(text: said, said: said)
        need = described_class.new(values: AiAgents::Commerce::Values.new(sources.dup), kase: kase)
        expect([need.kinds, need.calculation?]).to eq([kinds, calculation])
      end
    end
  end
end
