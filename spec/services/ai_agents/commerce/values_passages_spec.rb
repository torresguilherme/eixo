require 'rails_helper'

# A long text of the company is read in passages, without the title it is under.
RSpec.describe AiAgents::Commerce::Values do
  def kinds(text)
    source = AiAgents::PromptBuilder::Source.new(id: 'K3', kind: 'document', title: 'guia.txt', text: text)
    described_class.new({ 'K3' => source }).all.select(&:percent?).map { |value| [value.kind, value.amount.to_f] }
  end

  it 'knows a discount by the paragraph when the title is in another passage' do
    expect(kinds('Paisagista cadastrado tem 12% nas mudas. No Pix, ganha 4% sobre os produtos. Os dois descontos não se somam.'))
      .to eq([[:off, 0.12], [:off, 0.04]])
  end

  it 'does not guess when the paragraph also speaks of an increase' do
    expect(kinds('Paisagista cadastrado tem 12% nas mudas. O desconto não vale com o acréscimo de domingo.')).to eq([])
  end
end
