require 'cgi'

module GoogleCalendar
  # Pushes a single calendar event to the assigned agent's Google Calendar,
  # refreshing the OAuth token first when needed. Failures are recorded on the
  # event and connection instead of bubbling up, so a broken Google connection
  # never blocks saving local events.
  class EventSync
    EVENTS_URL = 'https://www.googleapis.com/calendar/v3/calendars'.freeze

    def initialize(event)
      @event = event
    end

    def upsert
      return unless syncable?

      response = if event.google_event_id.present?
                   access_token.patch(event_url, body: payload.to_json, headers: json_headers)
                 else
                   access_token.post(collection_url, body: payload.to_json, headers: json_headers)
                 end
      apply_response(response)
    rescue StandardError => e
      record_failure(e)
    end

    def delete
      return unless syncable? && event.google_event_id.present?

      access_token.delete(event_url, headers: json_headers)
      event.update_columns(google_event_id: nil, google_synced_at: nil, google_sync_error: nil, updated_at: Time.current)
      touch_connection
    rescue StandardError => e
      record_failure(e)
    end

    private

    attr_reader :event

    def syncable?
      connection.present? && Configuration.configured?
    end

    # The calendar that receives the event is the one owned by the assigned
    # agent; without an assignee there is nothing to sync to.
    def connection
      return @connection if defined?(@connection)

      @connection = event.account.calendar_connections.connected.find_by(user_id: event.assigned_to_id) if event.assigned_to_id.present?
    end

    def access_token
      @access_token ||= begin
        token = OAuth2::AccessToken.new(
          Configuration.oauth_client,
          connection.access_token,
          refresh_token: connection.refresh_token
        )
        connection.token_expired? ? refresh(token) : token
      end
    end

    def refresh(token)
      refreshed = token.refresh!
      connection.update!(
        access_token: refreshed.token,
        refresh_token: refreshed.refresh_token.presence || connection.refresh_token,
        token_expires_at: refreshed.expires_at ? Time.at(refreshed.expires_at).utc : nil,
        status: :connected,
        last_sync_error: nil
      )
      refreshed
    end

    def payload
      {
        summary: event.title,
        description: event.description,
        location: event.location,
        status: event.canceled? ? 'cancelled' : 'confirmed',
        start: { dateTime: event.starts_at.iso8601, timeZone: time_zone },
        end: { dateTime: event.effective_ends_at.iso8601, timeZone: time_zone }
      }.compact
    end

    def time_zone
      Time.zone.tzinfo.name
    end

    def collection_url
      "#{EVENTS_URL}/#{escape(connection.google_calendar_id.presence || 'primary')}/events"
    end

    def event_url
      "#{collection_url}/#{escape(event.google_event_id)}"
    end

    def escape(value)
      CGI.escape(value.to_s)
    end

    def json_headers
      { 'Content-Type' => 'application/json' }
    end

    def apply_response(response)
      body = response.parsed
      event.update_columns(
        google_event_id: body['id'] || event.google_event_id,
        google_synced_at: Time.current,
        google_sync_error: nil,
        updated_at: Time.current
      )
      touch_connection
      event
    end

    def touch_connection
      connection.update_columns(last_synced_at: Time.current, last_sync_error: nil, updated_at: Time.current)
    end

    def record_failure(error)
      message = error.message.to_s.truncate(255)
      event.update_columns(google_sync_error: message, updated_at: Time.current) if event.persisted?
      connection&.update_columns(last_sync_error: message, status: CalendarConnection.statuses[:error], updated_at: Time.current)
      Rails.logger.error("GoogleCalendar::EventSync failed for event #{event.id}: #{error.message}")
    end
  end
end
