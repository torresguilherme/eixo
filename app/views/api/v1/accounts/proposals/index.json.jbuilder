json.meta do
  json.count @proposals_count
  json.current_page @current_page
end

json.payload do
  json.array! @proposals do |proposal|
    json.partial! 'api/v1/models/proposal_summary', formats: [:json], proposal: proposal
  end
end
