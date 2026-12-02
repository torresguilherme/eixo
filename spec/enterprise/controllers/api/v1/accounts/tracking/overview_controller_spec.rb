require 'rails_helper'

RSpec.describe 'Tracking Overview API', type: :request do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }

  before { account.enable_features!('tracking') }

  describe 'GET /api/v1/accounts/{account.id}/tracking/overview' do
    before do
      contact = create(:contact, account: account, name: 'Ana')
      link = create(:tracking_link, account: account, source: 'google', medium: 'cpc', investment: 50)
      click = create(:tracking_click, account: account, tracking_link: link, contact: contact, gclid: 'gclid-1')
      create(:tracking_touchpoint, account: account, contact: contact, tracking_click: click,
                                   source: 'google', medium: 'cpc', gclid: 'gclid-1')
      create(:deal, :won, account: account, contact: contact, value: 300)
    end

    it 'returns clicks, leads, sales and revenue totals' do
      get "/api/v1/accounts/#{account.id}/tracking/overview", headers: agent.create_new_auth_token

      expect(response).to have_http_status(:success)
      totals = response.parsed_body['totals']
      expect(totals['clicks']).to eq(1)
      expect(totals['leads']).to eq(1)
      expect(totals['sales']).to eq(1)
      expect(totals['revenue']).to eq(300.0)
    end

    it 'groups the lead under the google_ads channel' do
      get "/api/v1/accounts/#{account.id}/tracking/overview", headers: agent.create_new_auth_token

      channel = response.parsed_body['channels'].find { |entry| entry['channel'] == 'google_ads' }
      expect(channel).to include('leads' => 1, 'sales' => 1)
    end
  end
end
