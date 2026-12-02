require 'rails_helper'

RSpec.describe 'Tracking Links API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }

  before { account.enable_features!('tracking') }

  describe 'GET /api/v1/accounts/{account.id}/tracking/links' do
    let!(:link) { create(:tracking_link, account: account, name: 'Meta Campaign') }

    context 'when it is an authenticated agent' do
      it 'returns the links of the account' do
        get "/api/v1/accounts/#{account.id}/tracking/links", headers: agent.create_new_auth_token

        expect(response).to have_http_status(:success)
        expect(response.parsed_body['payload'].pluck('id')).to eq([link.id])
      end
    end

    context 'when the tracking feature is disabled' do
      before { account.disable_features!('tracking') }

      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/tracking/links", headers: administrator.create_new_auth_token

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when a link belongs to another account' do
      let!(:other_link) { create(:tracking_link) }

      it 'does not return it' do
        get "/api/v1/accounts/#{account.id}/tracking/links", headers: agent.create_new_auth_token

        expect(response.parsed_body['payload'].pluck('id')).not_to include(other_link.id)
      end
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/tracking/links' do
    let(:valid_params) do
      { tracking_link: { name: 'Google Leilão', source: 'google', medium: 'cpc', whatsapp_number: '+5511999999999' } }
    end

    context 'when it is an authenticated administrator' do
      it 'creates the link and derives a slug' do
        expect do
          post "/api/v1/accounts/#{account.id}/tracking/links",
               params: valid_params, headers: administrator.create_new_auth_token, as: :json
        end.to change(TrackingLink, :count).by(1)

        expect(response).to have_http_status(:success)
        expect(response.parsed_body['payload']).to include('slug' => 'google-leilao')
      end
    end

    context 'when it is an agent' do
      it 'returns unauthorized' do
        post "/api/v1/accounts/#{account.id}/tracking/links",
             params: valid_params, headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/tracking/links/{id}' do
    let!(:link) { create(:tracking_link, account: account) }

    context 'when it is an authenticated administrator' do
      it 'deletes the link' do
        expect do
          delete "/api/v1/accounts/#{account.id}/tracking/links/#{link.id}",
                 headers: administrator.create_new_auth_token
        end.to change(TrackingLink, :count).by(-1)

        expect(response).to have_http_status(:success)
      end
    end
  end
end
