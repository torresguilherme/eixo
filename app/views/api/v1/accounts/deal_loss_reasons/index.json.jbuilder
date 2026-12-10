json.payload do
  json.array! @deal_loss_reasons do |deal_loss_reason|
    json.partial! 'api/v1/models/deal_loss_reason', formats: [:json], lost_reason: deal_loss_reason
  end
end
