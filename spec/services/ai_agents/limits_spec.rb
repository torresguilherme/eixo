require 'rails_helper'

RSpec.describe AiAgents::Limits do
  let(:account) { create(:account) }
  let(:agent) { create(:ai_agent, account: account) }
  let(:conversation) { create(:conversation, account: account) }

  it 'uses safe defaults and keeps custom values within bounds' do
    agent.update!(settings: { 'limits' => { 'max_regenerations' => 9, 'request_timeout' => 1, 'max_input_tokens' => '4000' } })
    limits = agent.reload.limits

    expect(limits.max_regenerations).to eq(2)
    expect(limits.request_timeout).to eq(5)
    expect(limits.max_input_tokens).to eq(4000)
    expect(limits.calls_per_message).to eq(4)
  end

  it 'counts calls of the last 24 hours, per conversation and per company' do
    agent.update!(settings: { 'limits' => { 'calls_per_conversation_per_day' => 3, 'calls_per_account_per_day' => 5 } })
    AiAgentRun.create!(account: account, conversation: conversation, trigger_message_id: 1, status: 'sent', calls_count: 3)
    AiAgentRun.create!(account: account, conversation: conversation, trigger_message_id: 2, status: 'sent', calls_count: 9,
                       created_at: 2.days.ago)
    limits = agent.reload.limits

    expect(limits.exceeded(account_id: account.id, conversation_id: conversation.id)).to eq('limit_conversation')
    expect(limits.exceeded(account_id: account.id)).to be_nil
    AiAgentRun.create!(account: account, sandbox: true, status: 'sent', calls_count: 2)
    expect(limits.exceeded(account_id: account.id)).to eq('limit_account')
    expect(limits.exceeded(account_id: create(:account).id)).to be_nil
  end
end
