require 'rails_helper'

RSpec.describe 'Finance Pix receipts API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }
  let(:finance_viewer) do
    create(:user, account: account).tap do |user|
      user.account_users.first.update!(finance_permissions: %w[finance_view finance_export])
    end
  end
  let(:path) { "/api/v1/accounts/#{account.id}/finance/pix_receipts" }

  before { account.enable_features!('pix', 'finance') }

  it 'shows the agent only paid, unposted charges from the account' do
    create(:finance_account, account: account, currency: 'USD')
    unposted = create(:pix_charge, account: account, status: :paid)
    create(:pix_charge, account: account)
    create(:pix_charge, status: :paid)
    create(:finance_account, account: account)
    create(:pix_charge, account: account, status: :paid)

    get path, headers: finance_viewer.create_new_auth_token

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body['payload']).to contain_exactly(
      'id' => unposted.id, 'description' => unposted.description, 'amount' => unposted.amount.to_f, 'paid_at' => unposted.paid_at.to_i
    )
  end

  it 'recovers a payment after an account is configured and reuses the same entry on retries' do
    create(:finance_account, account: account, currency: 'USD')
    charge = create(:pix_charge, account: account, status: :paid)
    endpoint = "#{path}/#{charge.id}/reconcile"
    headers = administrator.create_new_auth_token
    post endpoint, headers: headers
    expect(response).to have_http_status(:unprocessable_entity)

    receiver = FinanceAccount.create!(account_id: account.id, name: 'Receiving account', kind: :bank, currency: 'BRL')
    expect { post endpoint, headers: headers }.to change(FinanceTransaction, :count).by(1)
    expect(response).to have_http_status(:ok)
    transaction = FinanceTransaction.find_by!(pix_charge_id: charge.id)
    expect(transaction).to have_attributes(finance_account_id: receiver.id, amount: charge.amount, paid_at: charge.paid_at, status: 'paid')

    expect { post endpoint, headers: headers }.not_to change(FinanceTransaction, :count)
    expect(response.parsed_body.dig('payload', 'finance_transaction_id')).to eq(transaction.id)
    get path, headers: headers
    expect(response.parsed_body['payload']).to be_empty
  end

  it 'rejects reconciliation by an agent' do
    charge = create(:pix_charge, account: account, status: :paid)

    post "#{path}/#{charge.id}/reconcile", headers: agent.create_new_auth_token

    expect(response).to have_http_status(:unauthorized)
  end

  it 'lets a delegate reconcile a paid Pix without granting export or manual settlement' do
    agent.account_users.first.update!(finance_permissions: ['finance_confirm'])
    create(:finance_account, account: account, currency: 'USD')
    paid = create(:pix_charge, account: account, status: :paid)
    pending = create(:pix_charge, account: account, created_by: agent)
    create(:finance_account, account: account, currency: 'BRL')
    headers = agent.create_new_auth_token

    expect { post "#{path}/#{paid.id}/reconcile", headers: headers }.to change(FinanceTransaction, :count).by(1)
    expect(response).to have_http_status(:ok)
    expect(FinanceTransaction.find_by!(pix_charge_id: paid.id).amount).to eq(paid.amount)

    get path, headers: headers
    expect(response).to have_http_status(:ok)
    get "/api/v1/accounts/#{account.id}/finance/transactions/export", headers: headers
    expect(response).to have_http_status(:unauthorized)

    patch "/api/v1/accounts/#{account.id}/pix_charges/#{pending.id}",
          params: { pix_charge: { status: 'paid' } }, headers: headers, as: :json
    expect(pending.reload).to be_pending
    expect(FinanceTransaction.exists?(pix_charge_id: pending.id)).to be(false)
  end

  it 'totals payable Pix and this month’s receipts independently for the account' do
    travel_to(Time.zone.local(2026, 12, 16, 12)) do
      create(:pix_charge, account: account, amount: 100, expires_at: 1.day.from_now)
      create(:pix_charge, account: account, amount: 900, expires_at: 1.day.ago)
      create(:pix_charge, account: account, amount: 200, status: :paid)
      create(:pix_charge, account: account, amount: 300, status: :paid, paid_at: 1.month.ago)
      create(:pix_charge, amount: 400, status: :paid)

      get "#{path}/summary", headers: administrator.create_new_auth_token

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body['payload']).to eq('payable_amount' => 100.0, 'received_this_month' => 200.0)
    end
  end

  it 'rejects reconciliation of an unpaid charge or a charge from another account' do
    pending_charge = create(:pix_charge, account: account)
    other_charge = create(:pix_charge, status: :paid)
    headers = administrator.create_new_auth_token

    [pending_charge, other_charge].each do |charge|
      post "#{path}/#{charge.id}/reconcile", headers: headers
      expect(response).to have_http_status(:not_found)
    end
  end
end
