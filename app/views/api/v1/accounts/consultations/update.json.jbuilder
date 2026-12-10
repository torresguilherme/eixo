json.payload do
  json.partial! 'api/v1/models/consultation', formats: [:json], consultation: @consultation
end
