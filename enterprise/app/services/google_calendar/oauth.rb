module GoogleCalendar
  # Builds the Google authorization URL and signs the callback state so an
  # unauthenticated callback can safely resolve the account and user it belongs
  # to. The state is a Rails message verifier token with a short expiry.
  class Oauth
    SCOPE = 'openid email https://www.googleapis.com/auth/calendar.events'.freeze
    STATE_PURPOSE = 'google_calendar_oauth'
    STATE_EXPIRY = 15.minutes

    class << self
      def authorization_url(account:, user:)
        Configuration.oauth_client.auth_code.authorize_url(
          redirect_uri: Configuration.redirect_uri,
          scope: SCOPE,
          access_type: 'offline',
          prompt: 'consent',
          state: generate_state(account: account, user: user)
        )
      end

      def exchange_code(code)
        Configuration.oauth_client.auth_code.get_token(code, redirect_uri: Configuration.redirect_uri)
      end

      def generate_state(account:, user:)
        verifier.generate(
          { 'account_id' => account.id, 'user_id' => user.id },
          expires_in: STATE_EXPIRY,
          purpose: STATE_PURPOSE
        )
      end

      def verify_state(state)
        return nil if state.blank?

        verifier.verified(state, purpose: STATE_PURPOSE)
      end

      private

      def verifier
        Rails.application.message_verifier(STATE_PURPOSE)
      end
    end
  end
end
