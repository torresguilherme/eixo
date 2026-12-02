json.payload do
  json.partial! 'api/v1/models/calendar_event', formats: [:json], calendar_event: @calendar_event
end
