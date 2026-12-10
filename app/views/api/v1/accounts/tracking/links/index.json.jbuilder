json.payload do
  json.array! @tracking_links do |tracking_link|
    json.partial! 'api/v1/models/tracking_link', formats: [:json], tracking_link: tracking_link
  end
end
