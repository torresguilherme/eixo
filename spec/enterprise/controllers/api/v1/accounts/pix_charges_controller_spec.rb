require 'rails_helper'

RSpec.describe 'Pix charges API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }

  before { account.enable_features!('pix') }

  describe 'GET /api/v1/accounts/{account.id}/pix_charges' do
    let!(:charge) { create(:pix_charge, account: account, description: 'Cobrança A') }

    it 'returns the charges of the account' do
      get "/api/v1/accounts/#{account.id}/pix_charges", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([charge.id])
    end

    it 'filters by status' do
      create(:pix_charge, account: account, status: 'paid')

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
    let(:charge) { create(:pix_charge, account: account) }

    it 'returns the charge with its BR Code' do
      get "/api/v1/accounts/#{account.id}/pix_charges/#{charge.id}", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['br_code']).to start_with('000201')
      expect(response.parsed_body['payload']['webhook_path']).to eq("/webhooks/pix/#{charge.webhook_token}")
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/pix_charges' do
    let(:valid_params) do
      {
        pix_charge: {
          description: 'Pedido 42',
          amount: 150.5,
          pix_key: 'financeiro@eixo.com',
          receiver_name: 'EIXO LTDA',
          receiver_city: 'SAO PAULO'
        }
      }
    end

    it 'creates the charge' do
      expect do
        post "/api/v1/accounts/#{account.id}/pix_charges", params: valid_params,
                                                           headers: agent.create_new_auth_token, as: :json
      end.to change(PixCharge, :count).by(1)

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']['amount']).to eq(150.5)
    end

    it 'returns unprocessable entity without a pix key' do
      post "/api/v1/accounts/#{account.id}/pix_charges", params: { pix_charge: { amount: 10 } },
                                                         headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe 'PUT /api/v1/accounts/{account.id}/pix_charges/{id}' do
    let(:charge) { create(:pix_charge, account: account) }

    it 'marks the charge as paid and stamps paid_at' do
      put "/api/v1/accounts/#{account.id}/pix_charges/#{charge.id}",
          params: { pix_charge: { status: 'paid' } }, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(charge.reload.status).to eq('paid')
      expect(charge.paid_at).to be_present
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
