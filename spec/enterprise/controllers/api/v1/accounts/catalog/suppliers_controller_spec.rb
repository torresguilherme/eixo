require 'rails_helper'

RSpec.describe 'Catalog Suppliers API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }

  before { account.enable_features!('catalog') }

  describe 'GET /api/v1/accounts/{account.id}/catalog/suppliers' do
    let!(:supplier) { create(:catalog_supplier, account: account, name: 'Distribuidora') }

    it 'returns the suppliers of the account' do
      get "/api/v1/accounts/#{account.id}/catalog/suppliers", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([supplier.id])
    end

    it 'returns unauthorized when unauthenticated' do
      get "/api/v1/accounts/#{account.id}/catalog/suppliers"

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/catalog/suppliers' do
    let(:valid_params) { { catalog_supplier: { name: 'Fornecedor X', email: 'x@example.com' } } }

    it 'creates the supplier as administrator' do
      expect do
        post "/api/v1/accounts/#{account.id}/catalog/suppliers",
             params: valid_params, headers: administrator.create_new_auth_token, as: :json
      end.to change(CatalogSupplier, :count).by(1)

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']).to include('name' => 'Fornecedor X')
    end

    it 'forbids agents' do
      post "/api/v1/accounts/#{account.id}/catalog/suppliers",
           params: valid_params, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/catalog/suppliers/{id}' do
    let(:supplier) { create(:catalog_supplier, account: account) }

    it 'updates the supplier' do
      put "/api/v1/accounts/#{account.id}/catalog/suppliers/#{supplier.id}",
          params: { catalog_supplier: { phone: '+5511888888888' } },
          headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(supplier.reload.phone).to eq('+5511888888888')
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/catalog/suppliers/{id}' do
    let!(:supplier) { create(:catalog_supplier, account: account) }

    it 'deletes the supplier as administrator' do
      expect do
        delete "/api/v1/accounts/#{account.id}/catalog/suppliers/#{supplier.id}",
               headers: administrator.create_new_auth_token
      end.to change(CatalogSupplier, :count).by(-1)

      expect(response).to have_http_status(:success)
    end
  end
end
