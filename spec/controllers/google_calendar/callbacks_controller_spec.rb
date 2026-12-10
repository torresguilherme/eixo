require 'rails_helper'

RSpec.describe GoogleCalendar::CallbacksController, type: :request do
  let(:account) { create(:account) }
  let(:user) { create(:user, account: account) }

  before do
    account.enable_features!('calendar')
    allow(GoogleCalendar::Configuration).to receive(:configured?).and_return(true)
  end

  describe 'GET /google_calendar/callback' do
    it 'stores the connection and redirects back to the calendar settings' do
      token = instance_double(OAuth2::AccessToken, token: 'access-token', refresh_token: 'refresh-token',
                                                   expires_at: 1.hour.from_now.to_i, params: {})
      allow(GoogleCalendar::Oauth).to receive(:exchange_code).with('auth-code').and_return(token)
      state = GoogleCalendar::Oauth.generate_state(account: account, user: user)

      get '/google_calendar/callback', params: { code: 'auth-code', state: state }

      expect(response).to redirect_to(%r{/app/accounts/#{account.id}/calendar/connections\?status=connected})
      expect(account.calendar_connections.find_by(user_id: user.id)).to be_present
    end

    it 'redirects to the app without creating a connection when the state is invalid' do
      get '/google_calendar/callback', params: { code: 'auth-code', state: 'invalid' }

      expect(response).to redirect_to(%r{/app\z})
      expect(account.calendar_connections.count).to eq(0)
    end
  end
end
