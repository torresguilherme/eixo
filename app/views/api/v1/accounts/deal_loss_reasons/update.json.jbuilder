json.payload do
  json.partial! 'api/v1/models/deal_loss_reason', formats: [:json], lost_reason: @deal_loss_reason
end
