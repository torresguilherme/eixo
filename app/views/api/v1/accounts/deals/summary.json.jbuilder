json.payload do
  json.currency @summary[:currency]
  json.mixed_currency @summary[:mixed_currency]
  json.available_currencies @summary[:available_currencies]
  json.total_count @summary[:total_count]
  json.open_count @summary[:open_count]
  json.won_count @summary[:won_count]
  json.lost_count @summary[:lost_count]
  json.win_rate @summary[:win_rate]
  json.open_value @summary[:open_value]
  json.won_value @summary[:won_value]
  json.lost_value @summary[:lost_value]
  json.weighted_value @summary[:weighted_value]
  json.unweighted_count @summary[:unweighted_count]
  json.average_value @summary[:average_value]

  json.stage_breakdown @summary[:stage_breakdown] do |row|
    json.pipeline_stage_id row[:pipeline_stage_id]
    json.count row[:count]
    json.value row[:value]
  end

  json.assignee_breakdown @summary[:assignee_breakdown] do |row|
    json.assignee_id row[:assignee_id]
    json.assignee_name row[:assignee_name]
    json.count row[:count]
    json.value row[:value]
  end
end
