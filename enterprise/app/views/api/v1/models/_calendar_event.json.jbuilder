json.id calendar_event.id
json.account_id calendar_event.account_id
json.contact_id calendar_event.contact_id
json.deal_id calendar_event.deal_id
json.assigned_to_id calendar_event.assigned_to_id
json.created_by_id calendar_event.created_by_id
json.title calendar_event.title
json.description calendar_event.description
json.location calendar_event.location
json.kind calendar_event.kind
json.status calendar_event.status
json.starts_at calendar_event.starts_at&.iso8601
json.ends_at calendar_event.ends_at&.iso8601
json.duration_minutes calendar_event.duration_minutes
json.reminder_minutes_before calendar_event.reminder_minutes_before
json.reminder_sent_at calendar_event.reminder_sent_at&.to_i
json.google_event_id calendar_event.google_event_id
json.google_synced_at calendar_event.google_synced_at&.to_i
json.google_sync_error calendar_event.google_sync_error
json.created_at calendar_event.created_at.to_i
json.updated_at calendar_event.updated_at.to_i

json.contact do
  if calendar_event.contact
    json.id calendar_event.contact.id
    json.name calendar_event.contact.name
    json.email calendar_event.contact.email
    json.phone_number calendar_event.contact.phone_number
  end
end

json.deal do
  if calendar_event.deal
    json.id calendar_event.deal.id
    json.name calendar_event.deal.name
  end
end

json.assigned_to do
  if calendar_event.assigned_to
    json.id calendar_event.assigned_to.id
    json.name calendar_event.assigned_to.name
    json.available_name calendar_event.assigned_to.available_name
    json.email calendar_event.assigned_to.email
  end
end
