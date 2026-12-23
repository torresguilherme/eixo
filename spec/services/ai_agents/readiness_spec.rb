require 'rails_helper'

RSpec.describe AiAgents::Readiness do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:agent) { account.ai_agents.create!(name: 'Lia', enabled: true) }
  let!(:channel) { agent.channels.create!(account: account, inbox: inbox, mode: 'auto', schedule: 'always') }

  before do
    AiAgents::Versions.new(agent).start!
    build(:integrations_hook, account: account, app_id: 'openai', settings: { api_key: 'key' }).save!(validate: false)
  end

  def readiness
    described_class.new(account).for(agent.reload)
  end

  def run(status, reason = nil)
    AiAgentRun.create!(account: account, ai_agent: agent, status: status, outcome_reason: reason, calls_count: 1)
  end

  it 'says it answers only when the executor would answer' do
    expect(readiness).to eq(state: 'answering', blockers: [], channels: [{ id: channel.id, state: 'answering' }])
    expect(channel.reload).to be_answering_now
  end

  it 'reports the company pause although the agent is on and published' do
    AiAccountSetting.update_for!(account, paused_at: Time.current)

    expect(readiness).to include(state: 'company_paused', blockers: ['company_paused'])
    expect(channel.reload).not_to be_answering_now
  end

  it 'lists everything that stops the agent, the first thing to solve on top' do
    agent.versions.delete_all
    agent.update!(enabled: false)
    account.hooks.delete_all
    channel.destroy!

    expect(readiness).to include(state: 'unpublished', blockers: %w[unpublished agent_off no_channel no_provider])
  end

  it 'tells suggesting, a channel turned off and waiting for the hours apart' do
    channel.update!(mode: 'suggest')
    expect(readiness[:state]).to eq('suggesting')

    channel.update!(mode: 'off')
    expect(readiness[:state]).to eq('channel_off')

    channel.update!(mode: 'auto', schedule: 'outside_business_hours')
    expect(readiness[:state]).to eq('no_hours')

    inbox.update!(working_hours_enabled: true)
    inbox.working_hours.each { |hours| hours.update!(open_all_day: true, closed_all_day: false) }
    expect(readiness[:state]).to eq('waiting_hours')
  end

  it 'works when one of the channels works' do
    channel.update!(mode: 'off')
    agent.channels.create!(account: account, inbox: create(:inbox, account: account), mode: 'auto', schedule: 'always')

    expect(readiness[:state]).to eq('answering')
  end

  it 'reports a refused key until an answer works or the key changes' do
    run('sent')
    run('handed_off', 'provider_auth')
    expect(readiness[:state]).to eq('provider_refused')

    run('sent')
    expect(readiness[:state]).to eq('answering')

    run('handed_off', 'provider_auth')
    account.hooks.sole.tap { |hook| hook.updated_at = 1.minute.from_now }.save!(validate: false)
    expect(readiness[:state]).to eq('answering')
  end

  it 'does not take a timeout for a stopped agent' do
    run('handed_off', 'provider_timeout')

    expect(readiness[:state]).to eq('answering')
  end

  it 'reports the daily and the monthly limits' do
    agent.update!(settings: { 'limits' => { 'calls_per_account_per_day' => 1 } })
    run('sent')
    expect(readiness[:state]).to eq('limit_account')

    agent.update!(settings: {}, monthly_budget: { 'calls' => 1 })
    AiUsagePeriod.create!(account: account, month: AiUsagePeriod.month_at, agent_scope: agent.id, totals: { 'calls' => 1 })
    expect(readiness[:state]).to eq('monthly_calls')
  end
end
