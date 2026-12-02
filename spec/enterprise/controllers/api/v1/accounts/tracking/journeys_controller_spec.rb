require 'rails_helper'

RSpec.describe 'Tracking Journeys API', type: :request do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }

  before { account.enable_features!('tracking') }

  describe 'GET /api/v1/accounts/{account.id}/tracking/journeys' do
    it 'returns the attributed contacts with their milestones' do
      contact = create(:contact, account: account, name: 'Bruno')
      touchpoint = create(:tracking_touchpoint, account: account, contact: contact,
                                                source: 'instagram', medium: 'social', ref: 'ZFAAAAB')
      conversation = create(:conversation, account: account, contact: contact)
      first_message = create(:message, account: account, conversation: conversation, message_type: :incoming)
      create(:deal, :won, account: account, contact: contact, value: 120)

      get "/api/v1/accounts/#{account.id}/tracking/journeys", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      journey = response.parsed_body['payload'].first
      expect(journey).to include(
        'contact_id' => contact.id,
        'name' => 'Bruno',
        'source' => 'instagram',
        'ref' => 'ZFAAAAB',
        'won' => true,
        'revenue' => 120.0
      )
      expect(journey['click_at']).to eq(touchpoint.occurred_at.iso8601)
      expect(journey['first_message_at']).to eq(first_message.created_at.iso8601)
    end
  end
end
