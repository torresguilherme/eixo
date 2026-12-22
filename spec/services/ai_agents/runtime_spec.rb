require 'rails_helper'

RSpec.describe AiAgents::Runtime do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account, name: 'WhatsApp') }
  let(:other_inbox) { create(:inbox, account: account, name: 'Instagram') }
  let(:agent) do
    create(:ai_agent, account: account, inbox: inbox, instructions: 'Seja breve.', handoff_message: 'Vou chamar a equipe.',
                      settings: { 'rules' => %w[one_question], 'limits' => { 'calls_per_account_per_day' => 40 } })
  end
  let(:instagram) do
    AiAgentChannel.create!(account: account, ai_agent: agent, inbox: other_inbox,
                           settings: { 'handoff_message' => 'Te chamo no direct.', 'instructions' => 'Fale de promoções.',
                                       'rules' => %w[no_competitors] })
  end

  it "answers in a channel with that channel's inbox and overrides" do
    copy = described_class.build(agent, channel: instagram)

    expect(copy).to have_attributes(id: agent.id, inbox: other_inbox, handoff_message: 'Te chamo no direct.',
                                    instructions: "Seja breve.\nFale de promoções.", rules: %w[one_question no_competitors])
    expect(copy).to be_readonly
  end

  it 'uses a draft configuration, its channel overrides and the live limits' do
    draft = { 'name' => 'Bia', 'settings' => { 'tone' => 'formal' },
              'channels' => { other_inbox.id.to_s => { 'handoff_message' => 'Novo.' } } }
    config = described_class.snapshot(agent).merge(draft)

    copy = described_class.build(agent, channel: instagram, config: config)

    expect(copy).to have_attributes(name: 'Bia', tone: 'formal', handoff_message: 'Novo.')
    expect(copy.limits.calls_per_account_per_day).to eq(40)
    expect(agent.reload.name).to eq('Lia')
  end
end
