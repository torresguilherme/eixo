json.meta do
  json.configured GoogleCalendar::Configuration.configured?
end

json.payload do
  json.array! @calendar_connections do |calendar_connection|
    json.partial! 'api/v1/models/calendar_connection', formats: [:json], calendar_connection: calendar_connection
  end
end
