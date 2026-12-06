json.payload do
  json.partial! 'api/v1/models/pix_charge', formats: [:json], pix_charge: @pix_charge, include_webhook: true
end
