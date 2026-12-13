json.meta do
  json.count @deals_count
  json.current_page @current_page
end

json.payload do
  json.array! @deals do |deal|
    json.partial! 'api/v1/models/deal', formats: [:json], deal: deal
    json.board_insights @board_insights[deal.id]
  end
end
