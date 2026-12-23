class CalendarEventSyncJob < ApplicationJob
  class GoogleUnavailable < StandardError; end

  queue_as :low

  # The event already shows the failure when the attempts run out.
  retry_on(GoogleUnavailable, wait: :polynomially_longer, attempts: 5) { |_job, _error| nil }

  def perform(calendar_event_id)
    event = CalendarEvent.find_by(id: calendar_event_id)
    return if event.nil?

    sync = GoogleCalendar::EventSync.new(event)
    sync.upsert
    raise GoogleUnavailable if sync.retry_later?
  end
end
