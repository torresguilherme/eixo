require 'rails_helper'

RSpec.describe 'CRM deals visibility', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:other_agent) { create(:user, account: account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }
  let!(:own) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, assignee: agent, value: 100) }
  let!(:unassigned) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, assignee: nil, value: 10) }
  let!(:others) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, assignee: other_agent, value: 1000) }

  before { account.enable_features!('crm_pipeline') }

  def list_ids(user)
    get "/api/v1/accounts/#{account.id}/deals", headers: user.create_new_auth_token
    response.parsed_body['payload'].pluck('id')
  end

  it 'shows every deal to everybody by default' do
    expect(list_ids(agent)).to contain_exactly(own.id, unassigned.id, others.id)
  end

  context 'when each agent only sees their own deals' do
    before { account.update!(crm_deals_visibility: 'own') }

    it 'lists only the agent deals and the unassigned ones' do
      expect(list_ids(agent)).to contain_exactly(own.id, unassigned.id)
    end

    it 'keeps administrators seeing everything' do
      expect(list_ids(administrator)).to contain_exactly(own.id, unassigned.id, others.id)
    end

    it 'does not open a colleague deal or its timeline' do
      get "/api/v1/accounts/#{account.id}/deals/#{others.id}", headers: agent.create_new_auth_token
      expect(response).to have_http_status(:not_found)

      get "/api/v1/accounts/#{account.id}/deals/#{others.id}/timeline", headers: agent.create_new_auth_token
      expect(response).to have_http_status(:not_found)
    end

    it 'leaves colleague deals out of the summary' do
      get "/api/v1/accounts/#{account.id}/deals/summary", headers: agent.create_new_auth_token
      expect(response.parsed_body.to_s).not_to include('1110')
    end
  end

  it 'lets administrators turn the option on' do
    patch "/api/v1/accounts/#{account.id}",
          params: { crm_deals_visibility: 'own' }, headers: administrator.create_new_auth_token, as: :json

    expect(account.reload.crm_deals_visibility).to eq('own')
  end
end
