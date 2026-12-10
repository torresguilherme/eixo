json.payload do
  json.partial! 'api/v1/models/tracking_campaign', formats: [:json], tracking_campaign: @tracking_campaign
end
