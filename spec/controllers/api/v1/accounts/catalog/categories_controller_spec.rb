require 'rails_helper'

RSpec.describe 'Catalog Categories API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }

  before { account.enable_features!('catalog') }

  describe 'GET /api/v1/accounts/{account.id}/catalog/categories' do
    let!(:category) { create(:catalog_category, account: account, name: 'Bebidas') }

    context 'when it is an authenticated agent' do
      it 'returns the categories of the account' do
        get "/api/v1/accounts/#{account.id}/catalog/categories", headers: agent.create_new_auth_token

        expect(response).to have_http_status(:success)
        expect(response.parsed_body['payload'].pluck('id')).to eq([category.id])
      end
    end

    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/catalog/categories"

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when the catalog feature is disabled' do
      before { account.disable_features!('catalog') }

      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/catalog/categories", headers: administrator.create_new_auth_token

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when a category belongs to another account' do
      let!(:other_category) { create(:catalog_category) }

      it 'does not return it' do
        get "/api/v1/accounts/#{account.id}/catalog/categories", headers: agent.create_new_auth_token

        expect(response.parsed_body['payload'].pluck('id')).not_to include(other_category.id)
      end
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/catalog/categories' do
    let(:valid_params) { { catalog_category: { name: 'Eletronicos', position: 1 } } }

    context 'when it is an authenticated administrator' do
      it 'creates the category' do
        expect do
          post "/api/v1/accounts/#{account.id}/catalog/categories",
               params: valid_params, headers: administrator.create_new_auth_token, as: :json
        end.to change(CatalogCategory, :count).by(1)

        expect(response).to have_http_status(:success)
        expect(response.parsed_body['payload']).to include('name' => 'Eletronicos')
      end

      it 'returns unprocessable entity for invalid data' do
        post "/api/v1/accounts/#{account.id}/catalog/categories",
             params: { catalog_category: { name: '' } },
             headers: administrator.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context 'when it is an agent' do
      it 'returns unauthorized' do
        post "/api/v1/accounts/#{account.id}/catalog/categories",
             params: valid_params, headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/catalog/categories/{id}' do
    let(:category) { create(:catalog_category, account: account, name: 'Old') }

    context 'when it is an authenticated administrator' do
      it 'updates the category' do
        put "/api/v1/accounts/#{account.id}/catalog/categories/#{category.id}",
            params: { catalog_category: { name: 'Renamed' } },
            headers: administrator.create_new_auth_token, as: :json

        expect(response).to have_http_status(:success)
        expect(category.reload.name).to eq('Renamed')
      end
    end

    context 'when the category belongs to another account' do
      it 'returns not found' do
        other_category = create(:catalog_category)

        put "/api/v1/accounts/#{account.id}/catalog/categories/#{other_category.id}",
            params: { catalog_category: { name: 'Renamed' } },
            headers: administrator.create_new_auth_token, as: :json

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/catalog/categories/{id}' do
    let!(:category) { create(:catalog_category, account: account) }

    context 'when it is an authenticated administrator' do
      it 'deletes the category' do
        expect do
          delete "/api/v1/accounts/#{account.id}/catalog/categories/#{category.id}",
                 headers: administrator.create_new_auth_token
        end.to change(CatalogCategory, :count).by(-1)

        expect(response).to have_http_status(:success)
      end
    end

    context 'when it is an agent' do
      it 'returns unauthorized' do
        delete "/api/v1/accounts/#{account.id}/catalog/categories/#{category.id}",
               headers: agent.create_new_auth_token

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
