json.payload do
  json.array! @deal_stage_changes do |stage_change|
    json.partial! 'api/v1/models/deal_stage_change', formats: [:json], stage_change: stage_change
  end
end
