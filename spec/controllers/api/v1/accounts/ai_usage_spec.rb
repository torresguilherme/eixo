require 'rails_helper'

RSpec.describe 'AI usage', type: :request do
  let(:account) { create(:account) }
  let(:admin) { create(:user, :administrator, account: account) }
  let(:agent) { create(:ai_agent, account: account) }
  let(:headers) { admin.create_new_auth_token }
  let(:url) { "/api/v1/accounts/#{account.id}/ai_usage" }

  it 'aggregates only matching executions scoped to the account' do
    AiAgentRun.create!(account: account, ai_agent: agent, provider: 'custom', model: 'example', status: 'suggested', suggestion: true,
                       calls_count: 2, input_tokens: 123, output_tokens: 30)
    AiAgentRun.create!(account: create(:account), provider: 'custom', model: 'example', status: 'sent', suggestion: true, calls_count: 100)
    AiAgentRun.create!(account: account, ai_agent: agent, provider: 'custom', model: 'example', status: 'sent', calls_count: 4)

    get url, params: { type: 'suggestion', model: 'example', agent_id: agent.id, days: 7 }, headers: headers

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch('rows')).to contain_exactly(
      a_hash_including('calls_count' => 2, 'input_tokens' => 123, 'priced_runs' => 0, 'estimated_cost' => nil)
    )
  end

  it 'counts an automatic handoff due to provider failure without counting a normal handoff as a failure' do
    AiAgentRun.create!(account: account, ai_agent: agent, status: 'handed_off', outcome_reason: 'provider_unavailable', calls_count: 2, attempts: 2)
    AiAgentRun.create!(account: account, ai_agent: agent, status: 'handed_off', outcome_reason: 'model_handoff', calls_count: 1, attempts: 1)

    get url, params: { type: 'automatic' }, headers: headers

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch('rows')).to contain_exactly(
      a_hash_including('failures' => 1, 'calls_count' => 3, 'started_runs' => 2, 'attempts' => 3)
    )
  end

  it 'persists separate budgets and denies a regular attendant' do
    patch url, params: { budget: { calls: 100 } }, headers: headers, as: :json
    expect(response).to have_http_status(:ok)
    patch url, params: { agent_id: agent.id, budget: { tokens: 20_000 } }, headers: headers, as: :json
    expect(response).to have_http_status(:ok)

    member = create(:user, account: account)
    get url, headers: member.create_new_auth_token
    expect(response).to have_http_status(:unauthorized)
    expect(AiAccountSetting.for(account).monthly_budget).to eq('calls' => 100)
    expect(agent.reload.monthly_budget).to eq('tokens' => 20_000)
  end
end
