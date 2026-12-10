json.payload do
  json.partial! 'api/v1/models/deal', formats: [:json], deal: @deal
end
