json.payload do
  json.array! @tracking_campaigns do |tracking_campaign|
    json.partial! 'api/v1/models/tracking_campaign', formats: [:json], tracking_campaign: tracking_campaign
  end
end
