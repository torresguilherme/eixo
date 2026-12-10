require 'rails_helper'

RSpec.describe 'CRM reports API', type: :request do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }
  let(:url) { "/api/v1/accounts/#{account.id}/crm_report" }

  before { account.enable_features!('crm_pipeline') }

  it 'reports on the default pipeline for the current month' do
    pipeline = create(:pipeline, account: account, is_default: true)
    create(:pipeline_stage, pipeline: pipeline)

    get url, headers: agent.create_new_auth_token

    expect(response).to have_http_status(:success)
    expect(response.parsed_body.dig('payload', 'pipeline', 'id')).to eq(pipeline.id)
    expect(response.parsed_body['payload'].keys).to include('funnel', 'agents', 'goals')
  end

  it 'returns an empty payload for an account without pipelines' do
    get url, headers: agent.create_new_auth_token

    expect(response.parsed_body['payload']).to be_nil
  end

  it 'rejects an inverted or malformed period' do
    get url, params: { since: '2026-12-10', until: '2026-12-01' }, headers: agent.create_new_auth_token
    expect(response).to have_http_status(:unprocessable_entity)

    get url, params: { since: 'ontem' }, headers: agent.create_new_auth_token
    expect(response).to have_http_status(:unprocessable_entity)
  end
end
