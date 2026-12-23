require 'rails_helper'

RSpec.describe 'Pix charges API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }

  before { account.enable_features!('pix') }

  describe 'GET /api/v1/accounts/{account.id}/pix_charges' do
    let!(:charge) { create(:pix_charge, account: account, created_by: agent, description: 'Cobrança A') }

    it 'returns the charges of the account' do
      get "/api/v1/accounts/#{account.id}/pix_charges", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([charge.id])
    end

    it 'filters by status' do
      create(:pix_charge, account: account, created_by: agent, status: 'paid')

      get "/api/v1/accounts/#{account.id}/pix_charges", params: { status: 'paid' },
                                                        headers: agent.create_new_auth_token

      expect(response.parsed_body['payload'].length).to eq(1)
    end

    it 'returns unprocessable entity for an unknown status' do
      get "/api/v1/accounts/#{account.id}/pix_charges",
          params: { status: 'nope' }, headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body['error']).to eq(I18n.t('errors.filter.invalid'))
    end

    it 'does not return charges from another account' do
      other_charge = create(:pix_charge)

      get "/api/v1/accounts/#{account.id}/pix_charges", headers: agent.create_new_auth_token

      expect(response.parsed_body['payload'].pluck('id')).not_to include(other_charge.id)
    end

    it 'does not leak the per-charge webhook token in the list' do
      get "/api/v1/accounts/#{account.id}/pix_charges", headers: agent.create_new_auth_token

      payload = response.parsed_body['payload'].first
      expect(payload).not_to have_key('webhook_token')
      expect(payload).not_to have_key('webhook_path')
    end

    context 'when the pix feature is disabled' do
      it 'returns unauthorized' do
        account.disable_features!('pix')

        get "/api/v1/accounts/#{account.id}/pix_charges", headers: agent.create_new_auth_token

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/pix_charges"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'GET /api/v1/accounts/{account.id}/pix_charges/{id}' do
    let(:charge) { create(:pix_charge, account: account, created_by: agent) }

    it 'returns the charge with its BR Code and hides the webhook from a member' do
      get "/api/v1/accounts/#{account.id}/pix_charges/#{charge.id}", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['br_code']).to start_with('000201')
      expect(response.parsed_body['payload']).not_to have_key('webhook_path')
    end

    it 'exposes the webhook path to an administrator' do
      get "/api/v1/accounts/#{account.id}/pix_charges/#{charge.id}", headers: administrator.create_new_auth_token

      expect(response.parsed_body['payload']['webhook_path']).to eq("/webhooks/pix/#{charge.webhook_token}")
    end

    it 'points a paid charge to its receipt and says who confirmed it' do
      account.enable_features!('finance')
      create(:finance_account, account: account)
      charge.confirm_payment!

      get "/api/v1/accounts/#{account.id}/pix_charges/#{charge.id}", headers: administrator.create_new_auth_token, as: :json

      expect(response.parsed_body['payload']).to include('confirmation_source' => 'provider',
                                                         'finance_transaction_id' => charge.reload.finance_transaction.id)
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/pix_charges' do
    let(:charge_params) { { pix_charge: { description: 'Pedido 42', amount: 150.5 } } }

    context 'when the account receiver is configured' do
      before do
        account.update!(pix_key: 'financeiro@eixo.com', pix_receiver_name: 'EIXO LTDA', pix_receiver_city: 'SAO PAULO')
      end

      it 'creates the charge inheriting the account receiver' do
        expect do
          post "/api/v1/accounts/#{account.id}/pix_charges", params: charge_params,
                                                             headers: agent.create_new_auth_token, as: :json
        end.to change(PixCharge, :count).by(1)

        expect(response).to have_http_status(:success)
        charge = PixCharge.last
        expect(charge.amount).to eq(150.5)
        expect(charge.pix_key).to eq('financeiro@eixo.com')
        expect(charge.receiver_name).to eq('EIXO LTDA')
      end

      it 'ignores receiver fields sent by a member' do
        params = { pix_charge: { amount: 10, pix_key: 'hacker@evil.com', receiver_name: 'EVIL', receiver_city: 'X' } }

        post "/api/v1/accounts/#{account.id}/pix_charges", params: params,
                                                           headers: agent.create_new_auth_token, as: :json

        expect(PixCharge.last.pix_key).to eq('financeiro@eixo.com')
      end

      it 'ignores a status sent by a member' do
        post "/api/v1/accounts/#{account.id}/pix_charges", params: { pix_charge: { amount: 10, status: 'paid' } },
                                                           headers: agent.create_new_auth_token, as: :json

        expect(PixCharge.last).to be_pending
      end

      it 'lets an administrator set the receiver and the status' do
        params = { pix_charge: { amount: 10, status: 'paid', pix_key: 'admin@eixo.com',
                                 receiver_name: 'ADMIN', receiver_city: 'RIO' } }

        post "/api/v1/accounts/#{account.id}/pix_charges", params: params,
                                                           headers: administrator.create_new_auth_token, as: :json

        charge = PixCharge.last
        expect(charge.pix_key).to eq('admin@eixo.com')
        expect(charge).to be_paid
      end
    end

    context 'when the account receiver is not configured' do
      it 'returns unprocessable entity' do
        post "/api/v1/accounts/#{account.id}/pix_charges", params: charge_params,
                                                           headers: agent.create_new_auth_token, as: :json

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    it 'returns unprocessable entity without an amount' do
      post "/api/v1/accounts/#{account.id}/pix_charges", params: { pix_charge: { description: 'Sem valor' } },
                                                         headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/pix_charges/{id}' do
    let(:charge) { create(:pix_charge, account: account, created_by: agent) }

    it 'lets an administrator mark the charge as paid and stamps paid_at' do
      put "/api/v1/accounts/#{account.id}/pix_charges/#{charge.id}",
          params: { pix_charge: { status: 'paid' } }, headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(charge.reload.status).to eq('paid')
      expect(charge.paid_at).to be_present
    end

    it 'does not let a member mark the charge as paid' do
      put "/api/v1/accounts/#{account.id}/pix_charges/#{charge.id}",
          params: { pix_charge: { status: 'paid' } }, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(charge.reload).to be_pending
    end
  end

  describe 'GET /api/v1/accounts/{account.id}/pix_charges/receiver' do
    it 'returns the configured receiver to a member' do
      account.update!(pix_key: 'financeiro@eixo.com', pix_receiver_name: 'EIXO LTDA', pix_receiver_city: 'SAO PAULO')

      get "/api/v1/accounts/#{account.id}/pix_charges/receiver", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['configured']).to be(true)
      expect(response.parsed_body['payload']['pix_key']).to eq('financeiro@eixo.com')
    end

    it 'reports the receiver as not configured when it is blank' do
      get "/api/v1/accounts/#{account.id}/pix_charges/receiver", headers: agent.create_new_auth_token

      expect(response.parsed_body['payload']['configured']).to be(false)
    end
  end

  describe 'PATCH /api/v1/accounts/{account.id}/pix_charges/receiver' do
    let(:receiver_params) do
      { pix_receiver: { pix_key: 'financeiro@eixo.com', receiver_name: 'EIXO LTDA', receiver_city: 'SAO PAULO' } }
    end

    it 'forbids members' do
      patch(
        "/api/v1/accounts/#{account.id}/pix_charges/receiver",
        params: receiver_params,
        headers: agent.create_new_auth_token,
        as: :json
      )

      expect(response).to have_http_status(:unauthorized)
    end

    it 'lets an administrator configure the receiver' do
      patch(
        "/api/v1/accounts/#{account.id}/pix_charges/receiver",
        params: receiver_params,
        headers: administrator.create_new_auth_token,
        as: :json
      )

      expect(response).to have_http_status(:success)
      expect(account.reload.pix_key).to eq('financeiro@eixo.com')
      expect(account.pix_receiver_name).to eq('EIXO LTDA')
    end

    it 'returns unprocessable entity for an incomplete receiver' do
      patch "/api/v1/accounts/#{account.id}/pix_charges/receiver",
            params: { pix_receiver: { pix_key: 'financeiro@eixo.com' } },
            headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(account.reload.pix_key).to be_blank
    end
  end

  describe 'GET /api/v1/accounts/{account.id}/pix_charges/webhook' do
    it 'forbids members from reading the signing secret' do
      get "/api/v1/accounts/#{account.id}/pix_charges/webhook", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unauthorized)
    end

    it 'returns the signing secret to an administrator' do
      get "/api/v1/accounts/#{account.id}/pix_charges/webhook", headers: administrator.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['secret']).to be_present
    end
  end

  describe 'GET /api/v1/accounts/{account.id}' do
    it 'keeps the Pix webhook secret out of the settings serialized to members' do
      account.update!(pix_webhook_secret: 'super-secret')

      get "/api/v1/accounts/#{account.id}", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['settings']).not_to have_key('pix_webhook_secret')
      expect(response.parsed_body.to_json).not_to include('super-secret')
    end

    it 'stores the webhook secret outside the serialized settings' do
      account.update!(pix_webhook_secret: 'super-secret')

      expect(account.reload.settings).not_to have_key('pix_webhook_secret')
      expect(account.internal_attributes['pix_webhook_secret']).to eq('super-secret')
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/pix_charges/webhook/rotate' do
    it 'forbids members' do
      post "/api/v1/accounts/#{account.id}/pix_charges/webhook/rotate", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unauthorized)
    end

    it 'rotates the signing secret for an administrator' do
      account.update!(pix_webhook_secret: 'previous-secret')

      post "/api/v1/accounts/#{account.id}/pix_charges/webhook/rotate",
           headers: administrator.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(account.reload.pix_webhook_secret).to be_present
      expect(account.pix_webhook_secret).not_to eq('previous-secret')
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/pix_charges/{id}' do
    let!(:charge) { create(:pix_charge, account: account) }

    it 'allows administrators to delete' do
      expect do
        delete "/api/v1/accounts/#{account.id}/pix_charges/#{charge.id}",
               headers: administrator.create_new_auth_token
      end.to change(PixCharge, :count).by(-1)

      expect(response).to have_http_status(:success)
    end

    it 'forbids agents' do
      delete "/api/v1/accounts/#{account.id}/pix_charges/#{charge.id}", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
