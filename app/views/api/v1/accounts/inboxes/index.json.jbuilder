json.payload do
  json.array! @inboxes do |inbox|
    json.partial! 'api/v1/models/inbox', formats: [:json], resource: inbox
    # Most recent inbox activity, used by the channel health view to flag a
    # connected channel that has gone quiet. Preloaded in the controller to
    # avoid a query per inbox.
    json.last_message_activity_at inbox.latest_conversation&.last_activity_at
  end
end
