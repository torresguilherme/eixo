json.payload do
  json.partial! 'api/v1/models/proposal', formats: [:json], proposal: @proposal
end
