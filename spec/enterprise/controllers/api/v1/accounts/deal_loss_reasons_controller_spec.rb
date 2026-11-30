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
end
