json.payload do
  json.partial! 'api/v1/models/tracking_link', formats: [:json], tracking_link: @tracking_link

  json.recent_clicks @recent_clicks do |tracking_click|
    json.partial! 'api/v1/models/tracking_click', formats: [:json], tracking_click: tracking_click
  end
end
