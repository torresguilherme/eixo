require 'rails_helper'

RSpec.describe 'CRM Deal Loss Reasons API', type: :request do
  let(:account) { create(:account) }
  let(:administrator) { create(:user, :administrator, account: account) }
  let(:agent) { create(:user, account: account) }

  before { account.enable_features!('crm_pipeline') }

  describe 'GET /api/v1/accounts/{account.id}/deal_loss_reasons' do
    let!(:loss_reason) { create(:deal_loss_reason, account: account, name: 'Price') }

    context 'when it is an authenticated agent' do
      it 'returns the loss reasons of the account' do
        get "/api/v1/accounts/#{account.id}/deal_loss_reasons", headers: agent.create_new_auth_token

        expect(response).to have_http_status(:success)
        body = response.parsed_body
        expect(body['payload'].pluck('id')).to eq([loss_reason.id])
        expect(body['payload'].first['name']).to eq('Price')
      end

      it 'does not expose loss reasons from another account' do
        other_loss_reason = create(:deal_loss_reason)

        get "/api/v1/accounts/#{account.id}/deal_loss_reasons", headers: agent.create_new_auth_token

        expect(response.parsed_body['payload'].pluck('id')).not_to include(other_loss_reason.id)
      end
    end

    context 'when the account has no loss reasons yet' do
      it 'creates the default reasons so a deal can be closed as lost' do
        account.deal_loss_reasons.destroy_all

        get "/api/v1/accounts/#{account.id}/deal_loss_reasons", headers: agent.create_new_auth_token

        expect(response).to have_http_status(:success)
        expect(response.parsed_body['payload'].pluck('name')).to eq(I18n.t('crm.default_loss_reasons'))
        expect(account.deal_loss_reasons.count).to eq(I18n.t('crm.default_loss_reasons').size)
      end
    end

    context 'when the crm_pipeline feature is disabled' do
      before { account.disable_features!('crm_pipeline') }

      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/deal_loss_reasons", headers: administrator.create_new_auth_token

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when it is an unauthenticated user' do
      it 'returns unauthorized' do
        get "/api/v1/accounts/#{account.id}/deal_loss_reasons"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'POST /api/v1/accounts/{account.id}/deal_loss_reasons' do
    it 'creates a loss reason for an administrator' do
      post "/api/v1/accounts/#{account.id}/deal_loss_reasons",
           params: { deal_loss_reason: { name: 'Prazo', position: 3 } },
           headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload']).to include('name' => 'Prazo', 'position' => 3)
      expect(account.deal_loss_reasons.pluck(:name)).to include('Prazo')
    end

    it 'rejects a duplicate name' do
      create(:deal_loss_reason, account: account, name: 'Prazo')

      post "/api/v1/accounts/#{account.id}/deal_loss_reasons",
           params: { deal_loss_reason: { name: 'prazo' } },
           headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end

    it 'returns unauthorized for an agent' do
      post "/api/v1/accounts/#{account.id}/deal_loss_reasons",
           params: { deal_loss_reason: { name: 'Prazo' } },
           headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'PATCH /api/v1/accounts/{account.id}/deal_loss_reasons/{id}' do
    let!(:loss_reason) { create(:deal_loss_reason, account: account, name: 'Price') }

    it 'renames the loss reason' do
      patch "/api/v1/accounts/#{account.id}/deal_loss_reasons/#{loss_reason.id}",
            params: { deal_loss_reason: { name: 'Preço' } },
            headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:success)
      expect(loss_reason.reload.name).to eq('Preço')
    end

    it 'does not reach a loss reason from another account' do
      other_loss_reason = create(:deal_loss_reason)

      patch "/api/v1/accounts/#{account.id}/deal_loss_reasons/#{other_loss_reason.id}",
            params: { deal_loss_reason: { name: 'Hijack' } },
            headers: administrator.create_new_auth_token, as: :json

      expect(response).to have_http_status(:not_found)
      expect(other_loss_reason.reload.name).not_to eq('Hijack')
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/deal_loss_reasons/{id}' do
    let!(:loss_reason) { create(:deal_loss_reason, account: account, name: 'Price') }

    it 'deletes an unused loss reason' do
      delete "/api/v1/accounts/#{account.id}/deal_loss_reasons/#{loss_reason.id}",
             headers: administrator.create_new_auth_token

      expect(response).to have_http_status(:success)
      expect(DealLossReason.exists?(loss_reason.id)).to be(false)
    end

    it 'keeps a loss reason used by a lost deal' do
      create(:deal, account: account, status: :lost, lost_reason: loss_reason)

      delete "/api/v1/accounts/#{account.id}/deal_loss_reasons/#{loss_reason.id}",
             headers: administrator.create_new_auth_token

      expect(response).to have_http_status(:unprocessable_entity)
      expect(DealLossReason.exists?(loss_reason.id)).to be(true)
    end

    it 'returns unauthorized for an agent' do
      delete "/api/v1/accounts/#{account.id}/deal_loss_reasons/#{loss_reason.id}",
             headers: agent.create_new_auth_token

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
