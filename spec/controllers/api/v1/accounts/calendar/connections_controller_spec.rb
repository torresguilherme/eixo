require 'rails_helper'

RSpec.describe 'Calendar connections API', type: :request do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }
  let(:headers) { agent.create_new_auth_token }

  before { account.enable_features!('calendar') }

  describe 'GET /api/v1/accounts/{account.id}/calendar/connections' do
    let!(:connection) { create(:calendar_connection, account: account, user: agent) }

    it 'returns the connections of the current user' do
      get "/api/v1/accounts/#{account.id}/calendar/connections", headers: headers

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['payload'].pluck('id')).to eq([connection.id])
    end

    it 'never exposes the stored tokens' do
      get "/api/v1/accounts/#{account.id}/calendar/connections", headers: headers

      expect(response.parsed_body['payload'].first).not_to have_key('access_token')
    end

    it 'does not return connections of another user' do
      other = create(:calendar_connection, account: account)

      get "/api/v1/accounts/#{account.id}/calendar/connections", headers: headers

      expect(response.parsed_body['payload'].pluck('id')).not_to include(other.id)
    end
  end

  describe 'GET /api/v1/accounts/{account.id}/calendar/connections/authorization' do
    it 'returns the Google authorization url' do
      allow(GoogleCalendar::Configuration).to receive(:configured?).and_return(true)
      allow(GoogleCalendar::Oauth).to receive(:authorization_url)
        .and_return('https://accounts.google.com/o/oauth2/v2/auth?state=abc')

      get "/api/v1/accounts/#{account.id}/calendar/connections/authorization", headers: headers

      expect(response).to have_http_status(:success)
      expect(response.parsed_body['url']).to include('accounts.google.com')
    end

    it 'returns unprocessable entity when Google Calendar is not configured' do
      allow(GoogleCalendar::Configuration).to receive(:configured?).and_return(false)

      get "/api/v1/accounts/#{account.id}/calendar/connections/authorization", headers: headers

      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe 'DELETE /api/v1/accounts/{account.id}/calendar/connections/{id}' do
    let!(:connection) { create(:calendar_connection, account: account, user: agent) }

    it 'disconnects the calendar' do
      expect do
        delete "/api/v1/accounts/#{account.id}/calendar/connections/#{connection.id}", headers: headers
      end.to change(CalendarConnection, :count).by(-1)

      expect(response).to have_http_status(:success)
    end
  end
end
