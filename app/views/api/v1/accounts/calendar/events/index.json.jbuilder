json.meta do
  json.count @calendar_events_count
  json.current_page @current_page
end

json.payload do
  json.array! @calendar_events do |calendar_event|
    json.partial! 'api/v1/models/calendar_event', formats: [:json], calendar_event: calendar_event
  end
end
