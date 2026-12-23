require 'cgi'

# Pushes a single calendar event to the assigned agent's Google Calendar,
# refreshing the OAuth token first when needed. Failures are recorded instead of
# bubbling up, so a broken Google connection never blocks saving local events. Only
# a refused access marks the connection; see GoogleCalendar::Failure.
#
# The connection that owns the remote copy is stored on the event, so the
# copy can be moved to the new agent's calendar on reassignment and removed
# even when the assigned agent has no connected calendar.
#
# Sync bookkeeping is written with update_columns on purpose: CalendarEvent
# enqueues this sync from an after_commit callback, so saving the event through
# callbacks here would schedule the sync again in an endless loop.
class GoogleCalendar::EventSync
  # Someone removed the copy straight in Google: 404 when purged, 410 when in the trash.
  GONE = [404, 410].freeze
  EVENTS_URL = 'https://www.googleapis.com/calendar/v3/calendars'.freeze

  def initialize(event)
    @event = event
  end

  def upsert
    return unless GoogleCalendar::Configuration.configured?

    # Serialize syncs for the same event. Two jobs can overlap (e.g. a create
    # followed right away by an update), and without the lock both would see a
    # blank `google_event_id` and create two remote copies, orphaning one. The
    # row lock also reloads the event so `synced_in_target?` observes whatever
    # the previous sync committed.
    event.with_lock do
      detach_from_previous_calendar
      return if target_connection.blank?

      response = synced_in_target? ? patch_event : create_event
      apply_response(response)
    end
  rescue StandardError => e
    record_failure(e)
  end

  def delete
    return unless GoogleCalendar::Configuration.configured? && event.google_event_id.present?

    owner = event.google_calendar_connection || target_connection
    return if owner.blank?

    delete_remote(owner)
  rescue StandardError => e
    record_failure(e)
  end

  # A passing problem at Google: the job tries again.
  def retry_later?
    @failure == GoogleCalendar::Failure::UNAVAILABLE
  end

  private

  attr_reader :event

  # The calendar that should currently hold the event: the one owned by the
  # assigned agent. Without an assignee (or a connected calendar) there is
  # nothing to sync to, but a previous remote copy must still be removed.
  def target_connection
    return @target_connection if defined?(@target_connection)

    # A connection in error is tried too: when Google accepts it again, it heals by itself.
    connections = event.account.calendar_connections.where.not(status: :disconnected)
    @target_connection = connections.find_by(user_id: event.assigned_to_id) if event.assigned_to_id.present?
  end

  # When the event moved to another agent, remove the copy left in the
  # previous calendar before syncing to the new one.
  def detach_from_previous_calendar
    previous = event.google_calendar_connection
    return if previous.blank? || previous == target_connection

    delete_remote(previous)
  end

  def synced_in_target?
    return false if event.google_event_id.blank?

    # Rows synced before the owner column existed fall back to the target.
    event.google_calendar_connection_id.nil? || event.google_calendar_connection_id == target_connection.id
  end

  def patch_event
    request(target_connection, :patch, event_url(target_connection), body: payload.to_json)
  end

  def create_event
    request(target_connection, :post, collection_url(target_connection), body: payload.to_json)
  end

  def delete_remote(connection)
    request(connection, :delete, event_url(connection))
    clear_sync_state
    touch_connection(connection)
  end

  # OAuth2 raises on every 4xx and 5xx; a copy that is gone is an answer, not a failure.
  def request(connection, verb, url, **)
    @connection_in_use = connection
    access_token_for(connection).public_send(verb, url, headers: json_headers, **)
  rescue OAuth2::Error => e
    raise if verb == :post || GONE.exclude?(e.response.try(:status))

    e.response
  end

  def apply_response(response)
    # The remote event vanished (e.g. removed in Google Calendar); recreate it
    # under a fresh id instead of keeping the stale reference in memory.
    if GONE.include?(response.status)
      event.google_event_id = nil
      response = create_event
    end

    body = response.parsed
    event.update_columns( # rubocop:disable Rails/SkipsModelValidations
      google_event_id: body['id'] || event.google_event_id,
      google_calendar_connection_id: target_connection.id,
      google_synced_at: Time.current,
      google_sync_error: nil,
      updated_at: Time.current
    )
    touch_connection(target_connection)
    event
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

  def collection_url(connection)
    "#{EVENTS_URL}/#{escape(connection.google_calendar_id.presence || 'primary')}/events"
  end

  def event_url(connection)
    "#{collection_url(connection)}/#{escape(event.google_event_id)}"
  end

  def escape(value)
    CGI.escape(value.to_s)
  end

  def json_headers
    { 'Content-Type' => 'application/json' }
  end

  def access_token_for(connection)
    @access_tokens ||= {}
    @access_tokens[connection.id] ||= build_access_token(connection)
  end

  def build_access_token(connection)
    token = OAuth2::AccessToken.new(
      GoogleCalendar::Configuration.oauth_client,
      connection.access_token,
      refresh_token: connection.refresh_token
    )
    connection.token_expired? ? refresh(connection, token) : token
  end

  def refresh(connection, token)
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

  def touch_connection(connection)
    now = Time.current
    connection.update_columns(status: :connected, last_synced_at: now, last_sync_error: nil, updated_at: now) # rubocop:disable Rails/SkipsModelValidations
  end

  def clear_sync_state
    event.update_columns( # rubocop:disable Rails/SkipsModelValidations
      google_event_id: nil,
      google_calendar_connection_id: nil,
      google_synced_at: nil,
      google_sync_error: nil,
      updated_at: Time.current
    )
  end

  def record_failure(error)
    @failure = GoogleCalendar::Failure.kind(error)
    event.update_columns(google_sync_error: @failure, updated_at: Time.current) if event.persisted? # rubocop:disable Rails/SkipsModelValidations
    refuse_connection if @failure == GoogleCalendar::Failure::REAUTHORIZE
    Rails.logger.error("GoogleCalendar::EventSync failed for event #{event.id}: #{error.class.name} #{error.message}")
  end

  def refuse_connection
    @connection_in_use&.update_columns(status: :error, last_sync_error: @failure, updated_at: Time.current) # rubocop:disable Rails/SkipsModelValidations
  end
end
