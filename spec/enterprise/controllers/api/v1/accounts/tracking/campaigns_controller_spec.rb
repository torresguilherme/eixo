require 'rails_helper'

RSpec.describe 'Tracking Campaigns API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }

  before { account.enable_features!('tracking') }

  describe 'GET /api/v1/accounts/{account.id}/tracking/campaigns' do
    let!(:campaign) { create(:tracking_campaign, account: account, name: 'Black Friday') }

    it 'returns the campaigns of the account' do
      get "/api/v1/accounts/#{account.id}/tracking/campaigns", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('name')).to eq(['Black Friday'])
    end

    it 'returns unprocessable entity for an unknown status' do
      get "/api/v1/accounts/#{account.id}/tracking/campaigns",
          params: { status: 'nope' }, headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('errors.filter.invalid'))
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/tracking/campaigns' do
    let(:valid_params) do
      { tracking_campaign: { name: 'Natal', provider: 'meta_ads', objective: 'sales', spend: 500 } }
    end

    context 'when it is an authenticated administrator' do
      it 'creates the campaign' do
        expect do
          post "/api/v1/accounts/#{account.id}/tracking/campaigns",
               params: valid_params, headers: administrator.create_new_auth_token, as: :json
        end.to change(TrackingCampaign, :count).by(1)

        expect(response).to have_http_status(:success)
        expect(response.parsed_body['payload']).to include('name' => 'Natal', 'provider' => 'meta_ads')
      end
    end

    context 'when it is an agent' do
      it 'returns unauthorized' do
        post "/api/v1/accounts/#{account.id}/tracking/campaigns",
             params: valid_params, headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/tracking/campaigns/{id}' do
    let!(:campaign) { create(:tracking_campaign, account: account) }
    let!(:link) { create(:tracking_link, account: account, tracking_campaign: campaign) }

    it 'keeps the published link, only detaching it from the campaign' do
      delete "/api/v1/accounts/#{account.id}/tracking/campaigns/#{campaign.id}",
             headers: administrator.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(link.reload.tracking_campaign_id).to be_nil
    end
  end
end
