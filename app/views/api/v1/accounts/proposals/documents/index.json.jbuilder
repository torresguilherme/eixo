json.payload do
  json.array! @proposal_documents do |proposal_document|
    json.partial! 'api/v1/models/proposal_document', formats: [:json], proposal_document: proposal_document
  end
end
