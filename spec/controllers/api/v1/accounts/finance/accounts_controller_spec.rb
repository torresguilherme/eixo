require 'rails_helper'

RSpec.describe 'Finance accounts API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:finance_viewer) do
    create(:user, account: account).tap do |user|
      user.account_users.first.update!(finance_permissions: %w[finance_view finance_export])
    end
  end

  before { account.enable_features!('finance') }

  describe 'GET /api/v1/accounts/{account.id}/finance/accounts' do
    let!(:finance_account) { create(:finance_account, account: account, name: 'Banco A') }

    it 'returns the financial accounts of the account' do
      get "/api/v1/accounts/#{account.id}/finance/accounts", headers: finance_viewer.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([finance_account.id])
    end

    it 'shows the money in each account now, without what is still planned' do
      finance_account.update!(opening_balance: 100)
      { 'income' => 50, 'expense' => 20 }.each do |kind, amount|
        create(:finance_transaction, account: account, finance_account: finance_account, kind: kind, status: 'paid', amount: amount)
      end
      create(:finance_transaction, account: account, finance_account: finance_account, kind: 'income', status: 'planned', amount: 999)

      get "/api/v1/accounts/#{account.id}/finance/accounts", headers: finance_viewer.create_new_auth_token

      expect(response.parsed_body['payload'].first['current_balance']).to eq(130.0)
    end

    it 'does not return accounts from another account' do
      other = create(:finance_account)

      get "/api/v1/accounts/#{account.id}/finance/accounts", headers: finance_viewer.create_new_auth_token

      expect(response.parsed_body['payload'].pluck('id')).not_to include(other.id)
    end
  end

  describe 'GET /api/v1/accounts/{account.id}/finance/accounts for an account without any' do
    it 'creates the default BRL cash account once so a transaction always has an account' do
      2.times { get "/api/v1/accounts/#{account.id}/finance/accounts", headers: finance_viewer.create_new_auth_token }

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('name')).to eq([I18n.t('finance.default_account_name')])
      expect(account.finance_accounts.sole).to have_attributes(kind: 'cash', currency: 'BRL')
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/finance/accounts' do
    it 'lets an administrator create the financial account' do
      expect do
        post "/api/v1/accounts/#{account.id}/finance/accounts",
             params: { finance_account: { name: 'Caixa', kind: 'cash', currency: 'BRL' } },
             headers: administrator.create_new_auth_token, as: :json
      end.to change(FinanceAccount, :count).by(1)

      expect(response).to have_http_status(:success)
    end

    it 'forbids agents' do
      post "/api/v1/accounts/#{account.id}/finance/accounts",
           params: { finance_account: { name: 'Caixa', kind: 'cash', currency: 'BRL' } },
           headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(FinanceAccount.count).to eq(0)
    end

    it 'returns unprocessable entity without a name' do
      post "/api/v1/accounts/#{account.id}/finance/accounts",
           params: { finance_account: { kind: 'cash' } }, headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/finance/accounts/{id}' do
    let(:finance_account) { create(:finance_account, account: account) }

    it 'lets an administrator update the financial account' do
      put "/api/v1/accounts/#{account.id}/finance/accounts/#{finance_account.id}",
          params: { finance_account: { name: 'Conta atualizada' } }, headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(finance_account.reload.name).to eq('Conta atualizada')
    end

    it 'forbids agents' do
      put "/api/v1/accounts/#{account.id}/finance/accounts/#{finance_account.id}",
          params: { finance_account: { name: 'Conta atualizada' } }, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(finance_account.reload.name).not_to eq('Conta atualizada')
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/finance/accounts/{id}' do
    let!(:finance_account) { create(:finance_account, account: account) }

    it 'deletes the financial account' do
      expect do
        delete "/api/v1/accounts/#{account.id}/finance/accounts/#{finance_account.id}",
               headers: administrator.create_new_auth_token
      end.to change(FinanceAccount, :count).by(-1)

      expect(response).to have_http_status(:success)
    end

    it 'refuses to delete an account that still has entries' do
      create(:finance_transaction, account: account, finance_account: finance_account)

      expect do
        delete "/api/v1/accounts/#{account.id}/finance/accounts/#{finance_account.id}",
               headers: administrator.create_new_auth_token
      end.not_to change(FinanceAccount, :count)

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'forbids agents' do
      delete "/api/v1/accounts/#{account.id}/finance/accounts/#{finance_account.id}", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
