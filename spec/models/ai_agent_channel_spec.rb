require 'rails_helper'

RSpec.describe AiAgentChannel do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:agent) { create(:ai_agent, account: account, inbox: nil) }

  def channel(**attributes)
    described_class.new(account: account, ai_agent: agent, inbox: inbox, **attributes)
  end

  it 'gives an inbox to one agent only, also when two saves race' do
    channel.save!
    other = create(:ai_agent, account: account, inbox: nil)

    expect(described_class.new(account: account, ai_agent: other, inbox: inbox)).not_to be_valid
    expect do
      described_class.new(account: account, ai_agent: other, inbox: inbox).save!(validate: false)
    end.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it 'only joins an agent and an inbox of its own account' do
    expect(channel(inbox: create(:inbox))).not_to be_valid
    expect(channel(ai_agent: create(:ai_agent, inbox: nil))).not_to be_valid
  end

  it 'only accepts the known modes, schedules and rules' do
    expect(channel(mode: 'sometimes')).not_to be_valid
    expect(channel(schedule: 'weekends')).not_to be_valid
    expect(channel(settings: { 'rules' => ['made_up'] })).not_to be_valid
  end

  it 'keeps only the known overrides, trimmed' do
    record = channel(settings: { 'handoff_message' => '  Já te passo para a equipe. ', 'hack' => 'x', 'instructions' => '' })
    record.save!

    expect(record.settings).to eq('handoff_message' => 'Já te passo para a equipe.')
  end

  it 'answers outside business hours only on that schedule' do
    record = channel(schedule: 'outside_business_hours')

    allow(inbox).to receive(:out_of_office?).and_return(false)
    expect(record).not_to be_on_schedule
    allow(inbox).to receive(:out_of_office?).and_return(true)
    expect(record).to be_on_schedule
  end

  it 'keeps the legacy inbox column on the first channel, for a beta.15 rollback' do
    channel.save!
    second = create(:inbox, account: account)
    described_class.create!(account: account, ai_agent: agent, inbox: second)

    expect(agent.reload.inbox_id).to eq(inbox.id)

    agent.channels.find_by(inbox_id: inbox.id).destroy!
    expect(agent.reload.inbox_id).to eq(second.id)
  end
end
