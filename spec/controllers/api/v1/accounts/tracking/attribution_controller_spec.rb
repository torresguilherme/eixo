require 'rails_helper'

RSpec.describe 'Tracking Attribution API', type: :request do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }
  let(:contact) { create(:contact, account: account) }

  before { account.enable_features!('tracking') }

  describe 'POST /api/v1/accounts/{account.id}/tracking/attribution' do
    it 'records a manual touchpoint and fills the contact origin' do
      expect do
        post "/api/v1/accounts/#{account.id}/tracking/attribution",
             params: { contact_id: contact.id, source: 'Instagram', medium: 'organic' },
             headers: agent.create_new_auth_token, as: :json
      end.to change(TrackingTouchpoint, :count).by(1)

      expect(response).to have_http_status(:success)
      expect(contact.reload.additional_attributes['origin_source']).to eq('instagram')
    end

    it 'does not overwrite an existing first touch' do
      contact.update!(additional_attributes: { 'origin_source' => 'google' })

      post "/api/v1/accounts/#{account.id}/tracking/attribution",
           params: { contact_id: contact.id, source: 'instagram' },
           headers: agent.create_new_auth_token, as: :json

      expect(contact.reload.additional_attributes['origin_source']).to eq('google')
    end

    it 'returns unprocessable entity without a source or campaign' do
      post "/api/v1/accounts/#{account.id}/tracking/attribution",
           params: { contact_id: contact.id }, headers: agent.create_new_auth_token, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end
end
