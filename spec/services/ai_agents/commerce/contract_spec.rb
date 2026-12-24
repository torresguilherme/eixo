require 'rails_helper'

# Stages A and F: only codes, numbers and names pass from the model to the calculation.
RSpec.describe AiAgents::Commerce::Contract do
  def line(**changes)
    { 'item' => 'kit', 'value' => 'v1', 'quantity' => 2, 'times' => 1, 'adjust' => [], 'floor' => '' }.merge(changes.stringify_keys)
  end

  def parsed(*lines, id: 't1')
    described_class.calculations([{ 'id' => id, 'lines' => lines }])
  end

  def settle(line)
    kit = AiAgents::PromptBuilder::Source.new(id: 'C1', kind: 'catalog', text: 'Kit: R$ 7,00', name: 'Kit', price: 7.to_d)
    AiAgents::Commerce::Settlement.new(parsed(line), values: AiAgents::Commerce::Values.new({ 'C1' => kit }),
                                                     kase: AiAgents::Commerce::Case.new(text: '2 kits', said: '2 kits'), reply: '{{t1}}')
  end

  it 'reads the codes and quantities, never an amount' do
    expect(parsed(line(price: 1, unit_price: 0.01, total: 5))).to eq(
      [{ id: 't1', lines: [{ item: 'kit', value: 'v1', quantity: 2.to_d, times: 1, adjust: [], floor: nil }] }]
    )
  end

  ['7', 'R$ 7,00', '0.01', 'v1; DROP TABLE accounts', 'https://exemplo.test/v1', '`ls`', { 'v1' => 1 }, nil].each do |value|
    it "refuses #{value.inspect} as the code of a price" do
      settlement = settle(line(value: value))

      expect(settlement.quotes['t1']).not_to be_ok
      expect(settlement.proven).to eq([])
      expect(AiAgents::Commerce::Settlement).to be_unfilled(settlement.reply)
    end
  end

  [-1, 0, 'mil', nil, 1_000_000, Float::INFINITY].each do |quantity|
    it "refuses the quantity #{quantity.inspect}" do
      expect(settle(line(quantity: quantity)).quotes['t1']).not_to be_ok
    end
  end

  it 'survives anything that is not the format asked for' do
    [nil, 'texto', 5, {}, [1, 'a', nil], [{ 'id' => 't1' }], [{ 'id' => 'x', 'lines' => [line] }]].each do |junk|
      expect { described_class.calculations(junk) }.not_to raise_error
      expect { described_class.lookups(junk) }.not_to raise_error
    end
    expect(described_class.calculations([{ 'id' => 'x', 'lines' => [line] }])).to eq([])
  end

  it 'limits the calculations and the lookups, and only takes the read-only tools' do
    many = (0...20).map { |i| { 'id' => "t#{i}", 'lines' => [line] } }
    expect(described_class.calculations(many).size).to eq(described_class::MAX_CALCULATIONS)

    asked = %w[product price stock conditions freight knowledge].map { |tool| { 'tool' => tool, 'query' => 'kit' } }
    expect(described_class.lookups(asked).size).to eq(described_class::MAX_LOOKUPS)
    forbidden = %w[sql http shell update_price create_charge refund confirm_order].map { |tool| { 'tool' => tool, 'query' => 'kit' } }
    expect(described_class.lookups(forbidden)).to eq([])
  end
end
