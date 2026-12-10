require 'rails_helper'

RSpec.describe 'Catalog Product Variants API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:product) { create(:catalog_product, account: account) }

  before { account.enable_features!('catalog') }

  describe 'GET /api/v1/accounts/{account.id}/catalog/products/{product.id}/variants' do
    let!(:variant) { create(:catalog_product_variant, catalog_product: product, position: 1) }

    it 'returns the variants of the product' do
      get "/api/v1/accounts/#{account.id}/catalog/products/#{product.id}/variants",
          headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([variant.id])
    end

    it 'returns not found for a product from another account' do
      other_product = create(:catalog_product)

      get "/api/v1/accounts/#{account.id}/catalog/products/#{other_product.id}/variants",
          headers: agent.create_new_auth_token

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/catalog/products/{product.id}/variants' do
    let(:valid_params) { { catalog_product_variant: { name: 'Grande', price: 15 } } }

    it 'creates the variant inheriting the product account' do
      expect do
        post "/api/v1/accounts/#{account.id}/catalog/products/#{product.id}/variants",
             params: valid_params, headers: administrator.create_new_auth_token, as: :json
      end.to change(CatalogProductVariant, :count).by(1)

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']).to include('name' => 'Grande')
      expect(CatalogProductVariant.last.account_id).to eq(account.id)
    end

    it 'forbids agents' do
      post "/api/v1/accounts/#{account.id}/catalog/products/#{product.id}/variants",
           params: valid_params, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/catalog/products/{product.id}/variants/{id}' do
    let(:variant) { create(:catalog_product_variant, catalog_product: product) }

    it 'updates the variant' do
      put "/api/v1/accounts/#{account.id}/catalog/products/#{product.id}/variants/#{variant.id}",
          params: { catalog_product_variant: { price: 20 } },
          headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(variant.reload.price).to eq(20)
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/catalog/products/{product.id}/variants/{id}' do
    let!(:variant) { create(:catalog_product_variant, catalog_product: product) }

    it 'deletes the variant' do
      expect do
        delete "/api/v1/accounts/#{account.id}/catalog/products/#{product.id}/variants/#{variant.id}",
               headers: administrator.create_new_auth_token
      end.to change(CatalogProductVariant, :count).by(-1)

      expect(response).to have_http_status(:success)
    end
  end
end
