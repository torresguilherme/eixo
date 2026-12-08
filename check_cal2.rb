e = CalendarEvent.find(2)
puts "RESULT event2 status=#{e.status} google_event_id=#{e.google_event_id.inspect} sync_error=#{e.google_sync_error.inspect} synced_at=#{e.google_synced_at.inspect}"
