require 'rails_helper'

RSpec.describe 'Catalog Stock Movements API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let!(:product) { create(:catalog_product, account: account, stock_quantity: 10) }

  before { account.enable_features!('catalog') }

  describe 'GET /api/v1/accounts/{account.id}/catalog/products/{product.id}/stock_movements' do
    let!(:older) { create(:catalog_stock_movement, catalog_product: product, occurred_at: 2.days.ago) }
    let!(:newer) { create(:catalog_stock_movement, catalog_product: product, occurred_at: 1.day.ago) }

    it 'returns the movements newest first' do
      get "/api/v1/accounts/#{account.id}/catalog/products/#{product.id}/stock_movements",
          headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([newer.id, older.id])
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/catalog/products/{product.id}/stock_movements' do
    it 'registers an entry and raises the product stock' do
      post "/api/v1/accounts/#{account.id}/catalog/products/#{product.id}/stock_movements",
           params: { catalog_stock_movement: { movement_type: 'entry', quantity: 5 } },
           headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(product.reload.stock_quantity).to eq(15)
    end

    it 'registers an exit and lowers the product stock' do
      post "/api/v1/accounts/#{account.id}/catalog/products/#{product.id}/stock_movements",
           params: { catalog_stock_movement: { movement_type: 'exit', quantity: 4 } },
           headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(product.reload.stock_quantity).to eq(6)
    end

    it 'applies an adjustment as the absolute quantity' do
      post "/api/v1/accounts/#{account.id}/catalog/products/#{product.id}/stock_movements",
           params: { catalog_stock_movement: { movement_type: 'adjustment', quantity: 3 } },
           headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(product.reload.stock_quantity).to eq(3)
    end

    it 'rejects an exit larger than the available stock' do
      expect do
        post "/api/v1/accounts/#{account.id}/catalog/products/#{product.id}/stock_movements",
             params: { catalog_stock_movement: { movement_type: 'exit', quantity: 99 } },
             headers: agent.create_new_auth_token, as: :json
      end.not_to change(CatalogStockMovement, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(product.reload.stock_quantity).to eq(10)
    end

    it 'returns unauthorized when unauthenticated' do
      post "/api/v1/accounts/#{account.id}/catalog/products/#{product.id}/stock_movements",
           params: { catalog_stock_movement: { movement_type: 'entry', quantity: 1 } }, as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
