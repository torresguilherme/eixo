require 'rails_helper'

RSpec.describe 'Catalog Products API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }

  before { account.enable_features!('catalog') }

  describe 'GET /api/v1/accounts/{account.id}/catalog/products' do
    let!(:product) { create(:catalog_product, account: account, name: 'Coca-Cola', sku: 'COCA') }

    it 'returns the products of the account' do
      get "/api/v1/accounts/#{account.id}/catalog/products", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([product.id])
    end

    it 'returns unauthorized when unauthenticated' do
      get "/api/v1/accounts/#{account.id}/catalog/products"

      expect(response).to have_http_status(:unauthorized)
    end

    context 'with a free-text search' do
      let!(:other_product) { create(:catalog_product, account: account, name: 'Pizza', sku: 'PIZZA') }

      it 'matches by name case-insensitively' do
        get "/api/v1/accounts/#{account.id}/catalog/products",
            params: { q: 'coca' }, headers: agent.create_new_auth_token

        ids = response.parsed_body['payload'].pluck('id')
        expect(ids).to eq([product.id])
        expect(ids).not_to include(other_product.id)
      end

      it 'limits ordered SKU matches to the current account' do
        create(:catalog_product, account: account, name: 'Italian pizza', sku: 'PIZZA-2')
        create(:catalog_product, name: 'Foreign pizza', sku: 'PIZZA-1')

        get "/api/v1/accounts/#{account.id}/catalog/products",
            params: { q: 'PIZZA', limit: 1 }, headers: agent.create_new_auth_token

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body['payload'].pluck('name')).to eq(['Italian pizza'])
      end

      it 'rejects malformed or out-of-range limits' do
        headers = agent.create_new_auth_token
        ['51', '0', ['6']].each do |limit|
          get "/api/v1/accounts/#{account.id}/catalog/products", params: { limit: limit }, headers: headers

          expect(response).to have_http_status(:unprocessable_entity)
        end
      end
    end

    context 'with a category filter' do
      let(:category) { create(:catalog_category, account: account) }
      let!(:categorized) { create(:catalog_product, account: account, catalog_category: category) }

      it 'returns only products of the given category' do
        get "/api/v1/accounts/#{account.id}/catalog/products",
            params: { catalog_category_id: category.id }, headers: agent.create_new_auth_token

        expect(response.parsed_body['payload'].pluck('id')).to eq([categorized.id])
      end
    end

    context 'when the catalog feature is disabled' do
      before { account.disable_features!('catalog') }

      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/catalog/products", headers: administrator.create_new_auth_token

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'GET /api/v1/accounts/{account.id}/catalog/products/{id}' do
    let(:product) { create(:catalog_product, account: account, stock_quantity: 4) }
    let!(:variant) { create(:catalog_product_variant, catalog_product: product, name: 'Six pack') }

    it 'returns the product with its variants and available stock' do
      get "/api/v1/accounts/#{account.id}/catalog/products/#{product.id}", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      payload = response.parsed_body['payload']
      expect(payload['id']).to eq(product.id)
      expect(payload['variants'].pluck('id')).to eq([variant.id])
      expect(payload['available_stock']).to eq(4.0)
    end

    it 'returns not found for a product from another account' do
      other_product = create(:catalog_product)

      get "/api/v1/accounts/#{account.id}/catalog/products/#{other_product.id}", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:not_found)
    end

    it 'serializes a kit whose component product was removed without erroring' do
      part = create(:catalog_product, account: account, stock_quantity: 5)
      kit = create(:catalog_product, :kit, account: account)
      create(:catalog_product_component, account: account, parent_product: kit, component_product: part, quantity: 1)
      part.delete

      get "/api/v1/accounts/#{account.id}/catalog/products/#{kit.id}", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['components']).to eq([])
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/catalog/products' do
    let(:valid_params) { { catalog_product: { name: 'Cerveja', product_type: 'product', price: 8.5 } } }

    it 'creates the product as administrator' do
      expect do
        post "/api/v1/accounts/#{account.id}/catalog/products",
             params: valid_params, headers: administrator.create_new_auth_token, as: :json
      end.to change(CatalogProduct, :count).by(1)

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']).to include('name' => 'Cerveja', 'product_type' => 'product')
    end

    it 'returns unprocessable entity for invalid data' do
      post "/api/v1/accounts/#{account.id}/catalog/products",
           params: { catalog_product: { name: '' } },
           headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'forbids agents' do
      post "/api/v1/accounts/#{account.id}/catalog/products",
           params: valid_params, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/catalog/products/{id}' do
    let(:product) { create(:catalog_product, account: account, name: 'Old') }

    it 'updates the product as administrator' do
      put "/api/v1/accounts/#{account.id}/catalog/products/#{product.id}",
          params: { catalog_product: { name: 'New', price: 12.5 } },
          headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(product.reload.name).to eq('New')
      expect(product.price).to eq(12.5)
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/catalog/products/{id}' do
    let!(:product) { create(:catalog_product, account: account) }

    it 'deletes the product as administrator' do
      expect do
        delete "/api/v1/accounts/#{account.id}/catalog/products/#{product.id}",
               headers: administrator.create_new_auth_token
      end.to change(CatalogProduct, :count).by(-1)

      expect(response).to have_http_status(:success)
    end

    it 'forbids agents' do
      delete "/api/v1/accounts/#{account.id}/catalog/products/#{product.id}",
             headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
