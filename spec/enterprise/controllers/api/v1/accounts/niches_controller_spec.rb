require 'rails_helper'

RSpec.describe 'CRM Niches API', type: :request do
  let(:account) { create(:account, locale: 'pt_BR') }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }

  describe 'GET /api/v1/accounts/{account.id}/niches' do
    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/niches"

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when it is a regular agent' do
      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/niches", headers: agent.create_new_auth_token

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when it is an administrator' do
      it 'returns the localized niche catalog' do
        get "/api/v1/accounts/#{account.id}/niches", headers: administrator.create_new_auth_token

        expect(response).to have_http_status(:success)
        body = response.parsed_body
        real_estate = body['payload'].find { |niche| niche['key'] == 'real_estate' }
        expect(real_estate['label']).to eq('Imobiliária')
        expect(real_estate['recommended_features']).to include('labels')
        expect(body['meta']['current_niche']).to be_nil
      end

      it 'reports the current niche' do
        account.update!(custom_attributes: account.custom_attributes.merge('niche' => 'healthcare'))

        get "/api/v1/accounts/#{account.id}/niches", headers: administrator.create_new_auth_token

        expect(response.parsed_body['meta']['current_niche']).to eq('healthcare')
      end
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/niches/apply' do
    context 'when the niche is valid' do
      it 'applies the preset synchronously' do
        post "/api/v1/accounts/#{account.id}/niches/apply",
             params: { key: 'healthcare' }, headers: administrator.create_new_auth_token, as: :json

        expect(response).to have_http_status(:success)
        expect(response.parsed_body['payload']).to include('key' => 'healthcare', 'applied' => true)
        expect(account.pipelines.where(name: 'Funil de pacientes')).to exist
      end
    end

    context 'when the niche is unknown' do
      it 'returns unprocessable entity' do
        post "/api/v1/accounts/#{account.id}/niches/apply",
             params: { key: 'nope' }, headers: administrator.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context 'when it is a regular agent' do
      it 'returns unauthorized' do
        post "/api/v1/accounts/#{account.id}/niches/apply",
             params: { key: 'healthcare' }, headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
