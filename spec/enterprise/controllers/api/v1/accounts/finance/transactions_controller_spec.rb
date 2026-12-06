require 'rails_helper'

RSpec.describe 'Finance transactions API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:finance_account) { create(:finance_account, account: account) }

  before { account.enable_features!('finance') }

  describe 'GET /api/v1/accounts/{account.id}/finance/transactions' do
    let!(:transaction) { create(:finance_transaction, account: account, finance_account: finance_account, description: 'Venda A') }

    it 'returns the transactions of the account' do
      get "/api/v1/accounts/#{account.id}/finance/transactions", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([transaction.id])
    end

    it 'filters by kind' do
      create(:finance_transaction, account: account, finance_account: finance_account, kind: 'expense')

      get "/api/v1/accounts/#{account.id}/finance/transactions",
          params: { kind: 'expense' }, headers: agent.create_new_auth_token

      expect(response.parsed_body['payload'].length).to eq(1)
    end

    it 'returns unprocessable entity for a malformed start date' do
      get "/api/v1/accounts/#{account.id}/finance/transactions",
          params: { start_date: 'not-a-date' }, headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('errors.date_range.invalid'))
    end

    it 'returns unprocessable entity for an unknown status' do
      get "/api/v1/accounts/#{account.id}/finance/transactions",
          params: { status: 'nope' }, headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('errors.filter.invalid'))
    end

    it 'does not return transactions from another account' do
      other = create(:finance_transaction)

      get "/api/v1/accounts/#{account.id}/finance/transactions", headers: agent.create_new_auth_token

      expect(response.parsed_body['payload'].pluck('id')).not_to include(other.id)
    end

    context 'when the finance feature is disabled' do
      it 'returns unauthorized' do
        account.disable_features!('finance')

        get "/api/v1/accounts/#{account.id}/finance/transactions", headers: agent.create_new_auth_token

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/finance/transactions"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'GET /api/v1/accounts/{account.id}/finance/transactions/summary' do
    it 'returns the aggregated totals' do
      create(:finance_transaction, account: account, finance_account: finance_account,
                                   kind: 'income', status: 'paid', amount: 200)

      get "/api/v1/accounts/#{account.id}/finance/transactions/summary", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['income']['paid']).to eq(200.0)
    end

    it 'scopes the totals to the requested currency' do
      usd_account = create(:finance_account, account: account, currency: 'USD')
      create(:finance_transaction, account: account, finance_account: usd_account,
                                   kind: 'income', status: 'paid', amount: 42)

      get "/api/v1/accounts/#{account.id}/finance/transactions/summary",
          params: { currency: 'USD' }, headers: agent.create_new_auth_token

      expect(response.parsed_body['payload']['currency']).to eq('USD')
      expect(response.parsed_body['payload']['income']['paid']).to eq(42.0)
    end

    it 'accepts a valid date range' do
      get "/api/v1/accounts/#{account.id}/finance/transactions/summary",
          params: { start_date: '2026-01-01', end_date: '2026-01-31' }, headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['period']['start_date']).to be_present
    end

    it 'returns unprocessable entity for a malformed end date' do
      get "/api/v1/accounts/#{account.id}/finance/transactions/summary",
          params: { end_date: 'not-a-date' }, headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe 'GET /api/v1/accounts/{account.id}/finance/transactions/export' do
    let!(:transaction) do
      create(:finance_transaction, account: account, finance_account: finance_account, description: 'Venda Export')
    end

    it 'returns the matching entries as a CSV attachment' do
      get "/api/v1/accounts/#{account.id}/finance/transactions/export", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.content_type).to include('text/csv')
      expect(response.headers['Content-Disposition']).to include('finance-transactions-')
      expect(response.body).to include(transaction.description)
    end

    it 'applies the same filters as the list' do
      create(:finance_transaction, account: account, finance_account: finance_account,
                                   kind: 'expense', description: 'Compra Export')

      get "/api/v1/accounts/#{account.id}/finance/transactions/export",
          params: { kind: 'expense' }, headers: agent.create_new_auth_token

      expect(response.body).to include('Compra Export')
      expect(response.body).not_to include('Venda Export')
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/finance/transactions' do
    it 'lets an administrator create the transaction' do
      expect do
        post "/api/v1/accounts/#{account.id}/finance/transactions",
             params: { finance_transaction: { kind: 'income', status: 'planned', amount: 10, finance_account_id: finance_account.id } },
             headers: administrator.create_new_auth_token, as: :json
      end.to change(FinanceTransaction, :count).by(1)

      expect(response).to have_http_status(:success)
    end

    it 'forbids agents' do
      post "/api/v1/accounts/#{account.id}/finance/transactions",
           params: { finance_transaction: { kind: 'income', amount: 10, finance_account_id: finance_account.id } },
           headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(FinanceTransaction.count).to eq(0)
    end

    it 'returns unprocessable entity without a finance account' do
      post "/api/v1/accounts/#{account.id}/finance/transactions",
           params: { finance_transaction: { kind: 'income', amount: 10 } },
           headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/finance/transactions/{id}' do
    let(:transaction) { create(:finance_transaction, account: account, finance_account: finance_account) }

    it 'lets an administrator mark the transaction as paid and stamps paid_at' do
      put "/api/v1/accounts/#{account.id}/finance/transactions/#{transaction.id}",
          params: { finance_transaction: { status: 'paid' } }, headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(transaction.reload.status).to eq('paid')
      expect(transaction.paid_at).to be_present
    end

    it 'forbids agents' do
      put "/api/v1/accounts/#{account.id}/finance/transactions/#{transaction.id}",
          params: { finance_transaction: { status: 'paid' } }, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(transaction.reload.status).not_to eq('paid')
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/finance/transactions/{id}' do
    let!(:transaction) { create(:finance_transaction, account: account, finance_account: finance_account) }

    it 'deletes the transaction' do
      expect do
        delete "/api/v1/accounts/#{account.id}/finance/transactions/#{transaction.id}",
               headers: administrator.create_new_auth_token
      end.to change(FinanceTransaction, :count).by(-1)

      expect(response).to have_http_status(:success)
    end

    it 'forbids agents' do
      delete "/api/v1/accounts/#{account.id}/finance/transactions/#{transaction.id}", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
