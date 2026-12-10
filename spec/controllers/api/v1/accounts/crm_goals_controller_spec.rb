require 'rails_helper'

RSpec.describe 'CRM goals API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:base_url) { "/api/v1/accounts/#{account.id}/crm_goals" }

  before { account.enable_features!('crm_pipeline') }

  it 'lists the goals of the requested month' do
    goal = create(:crm_goal, account: account, period_start: Date.new(2026, 12, 1))
    create(:crm_goal, account: account, period_start: Date.new(2026, 11, 1))

    get base_url, params: { month: '2026-12' }, headers: agent.create_new_auth_token

    expect(response.parsed_body['payload'].pluck('id')).to eq([goal.id])
  end

  it 'lets an administrator set a goal for a salesperson' do
    post base_url, params: { crm_goal: { user_id: agent.id, period_start: '2026-12-15', target_value: 20_000, target_won_count: 8 } },
                   headers: administrator.create_new_auth_token, as: :json

    expect(response).to have_http_status(:success)
    expect(account.crm_goals.last).to have_attributes(user: agent, period_start: Date.new(2026, 12, 1), target_won_count: 8)
  end

  it 'does not let agents set goals' do
    post base_url, params: { crm_goal: { period_start: '2026-12-01', target_value: 1 } }, headers: agent.create_new_auth_token,
                   as: :json

    expect(response).to have_http_status(:unauthorized)
  end

  it 'returns unprocessable entity for a malformed month' do
    get base_url, params: { month: 'dezembro' }, headers: agent.create_new_auth_token

    expect(response).to have_http_status(:unprocessable_entity)
  end
end
