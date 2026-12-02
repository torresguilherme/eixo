module GoogleCalendar
  # Reads the Google Calendar OAuth credentials from the installation config,
  # falling back to environment variables the same way GlobalConfigService does
  # for every other integration.
  class Configuration
    CLIENT_ID_KEY = 'GOOGLE_CALENDAR_CLIENT_ID'
    CLIENT_SECRET_KEY = 'GOOGLE_CALENDAR_CLIENT_SECRET'
    REDIRECT_URI_KEY = 'GOOGLE_CALENDAR_REDIRECT_URI'
    CALLBACK_PATH = '/google_calendar/callback'

    class << self
      def client_id
        GlobalConfigService.load(CLIENT_ID_KEY, nil)
      end

      def client_secret
        GlobalConfigService.load(CLIENT_SECRET_KEY, nil)
      end

      def configured?
        client_id.present? && client_secret.present?
      end

      def base_url
        ENV.fetch('FRONTEND_URL', 'http://localhost:3000')
      end

      def redirect_uri
        GlobalConfigService.load(REDIRECT_URI_KEY, nil).presence || "#{base_url}#{CALLBACK_PATH}"
      end

      def oauth_client
        OAuth2::Client.new(
          client_id,
          client_secret,
          site: 'https://oauth2.googleapis.com',
          authorize_url: 'https://accounts.google.com/o/oauth2/v2/auth',
          token_url: '/token'
        )
      end
    end
  end
end
