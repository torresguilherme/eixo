require 'rails_helper'

RSpec.describe 'Finance transactions API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:finance_viewer) do
    create(:user, account: account).tap do |user|
      user.account_users.first.update!(finance_permissions: %w[finance_view finance_export])
    end
  end
  let(:finance_account) { create(:finance_account, account: account) }

  before { account.enable_features!('finance') }

  describe 'GET /api/v1/accounts/{account.id}/finance/transactions' do
    let!(:transaction) { create(:finance_transaction, account: account, finance_account: finance_account, description: 'Venda A') }

    it 'returns the transactions of the account' do
      get "/api/v1/accounts/#{account.id}/finance/transactions", headers: finance_viewer.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([transaction.id])
    end

    it 'filters by kind' do
      create(:finance_transaction, account: account, finance_account: finance_account, kind: 'expense')

      get "/api/v1/accounts/#{account.id}/finance/transactions",
          params: { kind: 'expense' }, headers: finance_viewer.create_new_auth_token

      expect(response.parsed_body['payload'].length).to eq(1)
    end

    it 'returns unprocessable entity for a malformed start date' do
      get "/api/v1/accounts/#{account.id}/finance/transactions",
          params: { start_date: 'not-a-date' }, headers: finance_viewer.create_new_auth_token

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('errors.date_range.invalid'))
    end

    it 'returns unprocessable entity for an unknown status' do
      get "/api/v1/accounts/#{account.id}/finance/transactions",
          params: { status: 'nope' }, headers: finance_viewer.create_new_auth_token

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('errors.filter.invalid'))
    end

    it 'does not return transactions from another account' do
      other = create(:finance_transaction)

      get "/api/v1/accounts/#{account.id}/finance/transactions", headers: finance_viewer.create_new_auth_token

      expect(response.parsed_body['payload'].pluck('id')).not_to include(other.id)
    end

    context 'when the finance feature is disabled' do
      it 'returns unauthorized' do
        account.disable_features!('finance')

        get "/api/v1/accounts/#{account.id}/finance/transactions", headers: finance_viewer.create_new_auth_token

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

      get "/api/v1/accounts/#{account.id}/finance/transactions/summary", headers: finance_viewer.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['income']['paid']).to eq(200.0)
    end

    it 'scopes the totals to the requested currency' do
      usd_account = create(:finance_account, account: account, currency: 'USD')
      create(:finance_transaction, account: account, finance_account: usd_account,
                                   kind: 'income', status: 'paid', amount: 42)

      get "/api/v1/accounts/#{account.id}/finance/transactions/summary",
          params: { currency: 'USD' }, headers: finance_viewer.create_new_auth_token

      expect(response.parsed_body['payload']['currency']).to eq('USD')
      expect(response.parsed_body['payload']['income']['paid']).to eq(42.0)
    end

    it 'accepts a valid date range' do
      get "/api/v1/accounts/#{account.id}/finance/transactions/summary",
          params: { start_date: '2026-01-01', end_date: '2026-01-31' }, headers: finance_viewer.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['period']['start_date']).to be_present
    end

    it 'returns unprocessable entity for a malformed end date' do
      get "/api/v1/accounts/#{account.id}/finance/transactions/summary",
          params: { end_date: 'not-a-date' }, headers: finance_viewer.create_new_auth_token

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe 'GET /api/v1/accounts/{account.id}/finance/transactions/export' do
    let!(:transaction) do
      create(:finance_transaction, account: account, finance_account: finance_account, description: 'Venda Export')
    end

    it 'returns the matching entries as a CSV attachment' do
      get "/api/v1/accounts/#{account.id}/finance/transactions/export", headers: finance_viewer.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.content_type).to include('text/csv')
      expect(response.headers['Content-Disposition']).to include('finance-transactions-')
      expect(response.body).to include(transaction.description)
    end

    it 'opens in a Brazilian spreadsheet: semicolons, decimal comma and the text as typed' do
      account.update!(locale: 'pt_BR')
      transaction.update!(description: 'Peças "A" & B', amount: 12.5)

      get "/api/v1/accounts/#{account.id}/finance/transactions/export", headers: finance_viewer.create_new_auth_token

      content = response.body.dup.force_encoding('UTF-8')
      expect(content).to start_with("\uFEFF")
      row = CSV.parse(content.delete_prefix("\uFEFF"), col_sep: ';', skip_blanks: true).last
      expect(row).to include('Peças "A" & B', '12,50')
    end

    it 'applies the same filters as the list' do
      create(:finance_transaction, account: account, finance_account: finance_account,
                                   kind: 'expense', description: 'Compra Export')

      get "/api/v1/accounts/#{account.id}/finance/transactions/export",
          params: { kind: 'expense' }, headers: finance_viewer.create_new_auth_token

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

  describe 'money rules' do
    let(:base_path) { "/api/v1/accounts/#{account.id}/finance/transactions" }

    it 'stores the exact amount the app sends' do
      post base_path, params: { finance_transaction: { kind: 'income', amount: '1500.50', finance_account_id: finance_account.id } },
                      headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(FinanceTransaction.last.amount).to eq(BigDecimal('1500.50'))
    end

    it 'refuses 1.500,00 instead of saving R$ 1,50' do
      expect do
        post base_path, params: { finance_transaction: { kind: 'income', amount: '1.500,00', finance_account_id: finance_account.id } },
                        headers: administrator.create_new_auth_token, as: :json
      end.not_to change(FinanceTransaction, :count)

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'refuses to delete a paid entry and keeps it' do
      paid = create(:finance_transaction, account: account, finance_account: finance_account, status: 'paid')

      expect do
        delete "#{base_path}/#{paid.id}", headers: administrator.create_new_auth_token
      end.not_to change(FinanceTransaction, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to include(I18n.t('finance.transactions.confirmed_not_deletable'))
    end

    it 'deletes a planned entry and keeps the trace of who deleted it' do
      planned = create(:finance_transaction, account: account, finance_account: finance_account, amount: '80.00')

      delete "#{base_path}/#{planned.id}", headers: administrator.create_new_auth_token

      expect(response).to have_http_status(:success)
      trace = FinanceTransactionChange.where(finance_transaction_id: planned.id).chronological.last
      expect(trace.action).to eq('destroyed')
      expect(trace.user_id).to eq(administrator.id)
      expect(trace.changed_fields['amount']).to eq(['80.00', nil])
    end

    it 'lists the history of an entry to members, with who changed it' do
      post base_path, params: { finance_transaction: { kind: 'income', amount: '100.00', finance_account_id: finance_account.id } },
                      headers: administrator.create_new_auth_token, as: :json
      entry = FinanceTransaction.last
      patch "#{base_path}/#{entry.id}", params: { finance_transaction: { amount: '120.00' } },
                                        headers: administrator.create_new_auth_token, as: :json

      get "#{base_path}/#{entry.id}/history", headers: finance_viewer.create_new_auth_token

      expect(response).to have_http_status(:success)
      payload = response.parsed_body['payload']
      expect(payload.pluck('action')).to eq(%w[created updated])
      expect(payload.last['changed_fields']['amount']).to eq(%w[100.00 120.00])
      expect(payload.last['user']['name']).to eq(administrator.name)
    end

    it 'opens the history of a deleted entry, only inside its own account' do
      planned = create(:finance_transaction, account: account, finance_account: finance_account)
      delete "#{base_path}/#{planned.id}", headers: administrator.create_new_auth_token
      other_account = create(:account).tap { |other| other.enable_features!('finance') }
      outsider = create(:user, :administrator, account: other_account)

      get "#{base_path}/#{planned.id}/history", headers: administrator.create_new_auth_token
      expect(response.parsed_body['payload'].pluck('action')).to eq(%w[created destroyed])

      get "/api/v1/accounts/#{other_account.id}/finance/transactions/#{planned.id}/history", headers: outsider.create_new_auth_token
      expect(response).to have_http_status(:not_found)

      get "#{base_path}/#{planned.id}/history", headers: outsider.create_new_auth_token
      expect(response).to have_http_status(:unauthorized)
    end

    it 'saves the day of the payment sent by the form and refuses a malformed one' do
      body = { finance_transaction: { kind: 'income', status: 'paid', amount: '10.00', finance_account_id: finance_account.id,
                                      paid_on: '2026-11-28' } }
      post base_path, params: body, headers: administrator.create_new_auth_token, as: :json
      expect(response.parsed_body['payload']['paid_on']).to eq('2026-11-28')

      body[:finance_transaction][:paid_on] = '28/11/2026'
      post base_path, params: body, headers: administrator.create_new_auth_token, as: :json
      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['attributes']).to include('paid_on')
    end

    it 'saves a retried creation once' do
      body = { finance_transaction: { kind: 'income', amount: '99.90', finance_account_id: finance_account.id, idempotency_key: 'form-1' } }

      expect do
        2.times { post base_path, params: body, headers: administrator.create_new_auth_token, as: :json }
      end.to change(FinanceTransaction, :count).by(1)
      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['id']).to eq(FinanceTransaction.last.id)

      body[:finance_transaction][:amount] = '10.00'
      post base_path, params: body, headers: administrator.create_new_auth_token, as: :json
      expect(response).to have_http_status(:conflict)
    end

    it 'returns the entry of the request that finished first' do
      existing = create(:finance_transaction, account: account, finance_account: finance_account, amount: '5.00', idempotency_key: 'k')
      # The first lookup happens before the other request commits.
      allow_any_instance_of(Api::V1::Accounts::Finance::TransactionsController) # rubocop:disable RSpec/AnyInstance
        .to receive(:entry_saved_before).and_return(nil, existing)

      post base_path, params: { finance_transaction: { kind: 'income', amount: '5.00', finance_account_id: finance_account.id,
                                                       idempotency_key: 'k' } },
                      headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['id']).to eq(existing.id)
    end

    it 'answers 409 to a change made over an outdated screen' do
      entry = create(:finance_transaction, account: account, finance_account: finance_account)
      seen = entry.lock_version
      entry.update!(amount: '55.00')

      patch "#{base_path}/#{entry.id}", params: { finance_transaction: { amount: '1.00', lock_version: seen } },
                                        headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:conflict)
      expect(entry.reload.amount).to eq(55)
    end

    it 'asks for a reason to change a confirmed entry' do
      paid = create(:finance_transaction, account: account, finance_account: finance_account, status: 'paid')

      patch "#{base_path}/#{paid.id}", params: { finance_transaction: { status: 'planned' } },
                                       headers: administrator.create_new_auth_token, as: :json
      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['attributes']).to include('change_reason')

      patch "#{base_path}/#{paid.id}", params: { finance_transaction: { status: 'canceled', change_reason: 'Duplicado' } },
                                       headers: administrator.create_new_auth_token, as: :json
      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['status']).to eq('canceled')
    end

    it 'registers a refund for administrators only' do
      paid = create(:finance_transaction, account: account, finance_account: finance_account, status: 'paid', amount: '100.00')
      body = { refund: { amount: '25.50', reason: 'Desistência', idempotency_key: 'r1' } }

      post "#{base_path}/#{paid.id}/refund", params: body, headers: agent.create_new_auth_token, as: :json
      expect(response).to have_http_status(:unauthorized)

      expect do
        2.times { post "#{base_path}/#{paid.id}/refund", params: body, headers: administrator.create_new_auth_token, as: :json }
      end.to change(FinanceTransaction, :count).by(1)
      expect(response.parsed_body['payload']).to include('kind' => 'expense', 'amount' => 25.5, 'reversal_of_id' => paid.id)

      get "#{base_path}/#{paid.id}", headers: finance_viewer.create_new_auth_token
      expect(response.parsed_body.dig('payload', 'refunds')).to contain_exactly(a_hash_including('amount' => 25.5, 'status' => 'paid'))
    end

    it 'refuses an ambiguous refund amount' do
      paid = create(:finance_transaction, account: account, finance_account: finance_account, status: 'paid', amount: '5000.00')

      post "#{base_path}/#{paid.id}/refund", params: { refund: { amount: '1.500,00', reason: 'x' } },
                                             headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(paid.reversals.count).to eq(0)
    end

    it 'lists overdue and upcoming entries apart' do
      late = create(:finance_transaction, account: account, finance_account: finance_account, due_date: 3.days.ago)
      ahead = create(:finance_transaction, account: account, finance_account: finance_account, due_date: 3.days.from_now)
      create(:finance_transaction, account: account, finance_account: finance_account, due_date: 3.days.ago, status: 'paid')

      get base_path, params: { due: 'overdue' }, headers: finance_viewer.create_new_auth_token
      expect(response.parsed_body['payload'].pluck('id', 'overdue')).to eq([[late.id, true]])

      get base_path, params: { due: 'upcoming' }, headers: finance_viewer.create_new_auth_token
      expect(response.parsed_body['payload'].pluck('id')).to eq([ahead.id])
    end

    it 'tells the app whether an entry can be deleted' do
      paid = create(:finance_transaction, account: account, finance_account: finance_account, status: 'paid')

      get "#{base_path}/#{paid.id}", headers: finance_viewer.create_new_auth_token

      expect(response.parsed_body['payload']['deletable']).to be(false)
    end
  end
end
