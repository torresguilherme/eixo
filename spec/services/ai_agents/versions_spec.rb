require 'rails_helper'

RSpec.describe AiAgents::Versions do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:user) { create(:user, :administrator, account: account) }
  let(:agent) do
    create(:ai_agent, account: account, inbox: inbox, name: 'Lia',
                      settings: { 'tone' => 'friendly', 'limits' => { 'calls_per_account_per_day' => 50 } })
  end
  let(:versions) { described_class.new(agent, user: user) }

  before { versions.start! }

  it 'starts with the agent as it is, published as version 1' do
    expect(versions.published).to have_attributes(number: 1, status: 'published', published_by: user)
    expect(versions.published.config).to include('name' => 'Lia', 'channels' => { inbox.id.to_s => {} })
    expect(versions.draft).to be_nil
  end

  it 'keeps edits in a draft that real conversations never read' do
    draft = versions.edit!('name' => 'Bia', 'settings' => { 'tone' => 'formal' })
    versions.edit!('settings' => { 'emoji_mode' => 'never' })

    expect(agent.reload).to have_attributes(name: 'Lia', tone: 'friendly', emoji_mode: 'moderate')
    expect(draft.reload).to have_attributes(number: 2, status: 'draft')
    expect(draft.config['settings']).to include('tone' => 'formal', 'emoji_mode' => 'never')
    expect(agent.versions.where(status: 'draft').count).to eq(1)
  end

  it 'refuses a draft that would not be a valid agent' do
    expect { versions.edit!('name' => '') }.to raise_error(ActiveRecord::RecordInvalid)
    expect { versions.edit!('settings' => { 'tone' => 'shouting' }) }.to raise_error(ActiveRecord::RecordInvalid)
    expect(versions.draft).to be_nil
  end

  it 'publishes the draft into the agent and its channels, archiving the previous version' do
    versions.edit!('name' => 'Bia', 'channels' => { inbox.id.to_s => { 'handoff_message' => 'Te passo agora.', 'x' => 1 } })

    published = versions.publish!(note: 'Nome novo')

    expect(agent.reload.name).to eq('Bia')
    expect(agent.channels.first.settings).to eq('handoff_message' => 'Te passo agora.')
    expect(published).to have_attributes(number: 2, status: 'published', note: 'Nome novo', published_by: user)
    expect(agent.versions.find_by(number: 1).status).to eq('archived')
    expect(versions.draft).to be_nil
  end

  it 'never versions the usage limits: they stay as the agent has them now' do
    versions.edit!('name' => 'Bia')
    agent.update!(settings: agent.settings.merge('limits' => { 'calls_per_account_per_day' => 10 }))

    versions.publish!

    expect(agent.reload.limits.calls_per_account_per_day).to eq(10)
    expect(versions.published.config['settings']).not_to have_key('limits')
  end

  it 'restores an old version into the draft, leaving the agent in use untouched' do
    versions.edit!('name' => 'Bia')
    versions.publish!
    old = agent.versions.find_by(number: 1)

    draft = versions.restore!(old)

    expect(draft).to have_attributes(status: 'draft', number: 3)
    expect(draft.config['name']).to eq('Lia')
    expect(agent.reload.name).to eq('Bia')
  end

  it 'discards the draft' do
    versions.edit!('name' => 'Bia')
    versions.discard!

    expect(versions.draft).to be_nil
    expect(agent.reload.name).to eq('Lia')
  end

  it 'refuses to publish without a draft' do
    expect { versions.publish! }.to raise_error(described_class::NoDraftError)
  end

  it 'lists what a draft changes' do
    draft = versions.edit!('name' => 'Bia', 'settings' => { 'emoji_mode' => 'never' })

    changes = AiAgents::VersionDiff.new(versions.published.config, draft.config).changes

    expect(changes).to contain_exactly({ field: 'name', before: 'Lia', after: 'Bia' },
                                       { field: 'settings.emoji_mode', before: nil, after: 'never' })
  end
end
