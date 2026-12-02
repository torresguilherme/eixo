json.payload do
  json.partial! 'api/v1/models/proposal_template', formats: [:json], proposal_template: @proposal_template
end
