json.payload do
  json.partial! 'api/v1/models/proposal_document', formats: [:json], proposal_document: @proposal_document
end
