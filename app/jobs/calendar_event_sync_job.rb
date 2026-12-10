class CalendarEventSyncJob < ApplicationJob
  queue_as :low

  def perform(calendar_event_id)
    event = CalendarEvent.find_by(id: calendar_event_id)
    return if event.nil?

    GoogleCalendar::EventSync.new(event).upsert
  end
end
