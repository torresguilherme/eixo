require 'rails_helper'

# The totals of a suggestion, when a person edits its text.
RSpec.describe AiAgents::Commerce::Recorded do
  def sources(text)
    { 'F1' => AiAgents::PromptBuilder::Source.new(id: 'F1', kind: 'faq', title: 'Kit', text: text) }
  end

  let(:text) { 'Kit louça: R$ 7,00 cada. No Pix há 5% de desconto.' }
  let(:calculations) do
    values = AiAgents::Commerce::Values.new(sources(text))
    kase = AiAgents::Commerce::Case.new(text: '60 kits no pix', said: '60 kits no pix')
    requests = [{ id: 't1', lines: [{ item: 'kit louça', value: 'v1', quantity: 60.to_d, times: 1.to_d, adjust: ['v2'], floor: nil }] }]
    settlement = AiAgents::Commerce::Settlement.new(requests, values: values, kase: kase, reply: 'No Pix fica {{t1}}.')
    JSON.parse(settlement.quotes.values.map { |quote| AiAgents::Commerce::Evidence.new(quote).as_json }.to_json)
  end

  it 'keeps the total while the price and the discount are the same' do
    recorded = described_class.new(calculations, sources(text))
    expect(recorded.proven).to include(399, 7)
    expect(recorded.settled).to eq([[:money, 7], [:percent, 5]])
    expect(recorded).to be_discounted
  end

  it 'drops it when either changed, or when there is nothing recorded' do
    expect(described_class.new(calculations, sources(text.sub('7,00', '8,00'))).proven).to eq([])
    expect(described_class.new(calculations, sources(text.sub('5%', '4%'))).proven).to eq([])
    expect(described_class.new(nil, sources(text)).proven).to eq([])
  end

  it 'answers whatever the check asks of the totals of a new reply' do
    asked = Rails.root.join('app/services/ai_agents/guard.rb').read.scan(/settlement\]?\)?&?\.(\w+\??)/).flatten.uniq
    expect(asked).to include('items')
    expect(asked - described_class.public_instance_methods(false).map(&:to_s)).to eq([])
  end
end
