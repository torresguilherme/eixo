json.payload do
  json.summary do
    json.total @metrics[:summary][:total]
    json.open_count @metrics[:summary][:open_count]
    json.won_count @metrics[:summary][:won_count]
    json.lost_count @metrics[:summary][:lost_count]
    json.win_rate @metrics[:summary][:win_rate]
  end

  # Money is split per currency; a value is never presented without its currency.
  json.currency_breakdown @metrics[:currency_breakdown] do |row|
    json.currency row[:currency]
    json.open_value row[:open_value].to_f
    json.won_value row[:won_value].to_f
    json.lost_value row[:lost_value].to_f
    json.weighted_value row[:weighted_value].to_f
    json.average_value row[:average_value].to_f
  end

  json.stage_breakdown @metrics[:stage_breakdown] do |row|
    json.stage do
      json.partial! 'api/v1/models/pipeline_stage', formats: [:json], pipeline_stage: row[:stage]
    end
    json.count row[:count]
    json.values row[:values] do |value|
      json.currency value[:currency]
      json.value value[:value].to_f
    end
  end

  json.assignee_breakdown @metrics[:assignee_breakdown] do |row|
    json.id row[:id]
    json.name row[:name]
    json.count row[:count]
    json.values row[:values] do |value|
      json.currency value[:currency]
      json.value value[:value].to_f
    end
  end
end
