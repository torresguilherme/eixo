require 'rails_helper'

RSpec.describe 'Finance categories API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:finance_viewer) do
    create(:user, account: account).tap do |user|
      user.account_users.first.update!(finance_permissions: %w[finance_view finance_export])
    end
  end

  before { account.enable_features!('finance') }

  describe 'GET /api/v1/accounts/{account.id}/finance/categories' do
    let!(:finance_category) { create(:finance_category, account: account, name: 'Vendas') }

    it 'returns the categories of the account' do
      get "/api/v1/accounts/#{account.id}/finance/categories", headers: finance_viewer.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([finance_category.id])
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/finance/categories' do
    it 'lets an administrator create the category' do
      expect do
        post "/api/v1/accounts/#{account.id}/finance/categories",
             params: { finance_category: { name: 'Marketing', kind: 'expense' } },
             headers: administrator.create_new_auth_token, as: :json
      end.to change(FinanceCategory, :count).by(1)

      expect(response).to have_http_status(:success)
    end

    it 'forbids agents' do
      post "/api/v1/accounts/#{account.id}/finance/categories",
           params: { finance_category: { name: 'Marketing', kind: 'expense' } },
           headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(FinanceCategory.count).to eq(0)
    end

    it 'returns unprocessable entity without a name' do
      post "/api/v1/accounts/#{account.id}/finance/categories",
           params: { finance_category: { kind: 'expense' } }, headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/finance/categories/{id}' do
    let(:finance_category) { create(:finance_category, account: account) }

    it 'lets an administrator update the category' do
      put "/api/v1/accounts/#{account.id}/finance/categories/#{finance_category.id}",
          params: { finance_category: { name: 'Atualizada' } }, headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(finance_category.reload.name).to eq('Atualizada')
    end

    it 'forbids agents' do
      put "/api/v1/accounts/#{account.id}/finance/categories/#{finance_category.id}",
          params: { finance_category: { name: 'Atualizada' } }, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(finance_category.reload.name).not_to eq('Atualizada')
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/finance/categories/{id}' do
    let!(:finance_category) { create(:finance_category, account: account) }

    it 'deletes the category' do
      expect do
        delete "/api/v1/accounts/#{account.id}/finance/categories/#{finance_category.id}",
               headers: administrator.create_new_auth_token
      end.to change(FinanceCategory, :count).by(-1)

      expect(response).to have_http_status(:success)
    end

    it 'forbids agents' do
      delete "/api/v1/accounts/#{account.id}/finance/categories/#{finance_category.id}", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
