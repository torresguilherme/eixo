json.payload do
  json.array! @proposal_templates do |proposal_template|
    json.partial! 'api/v1/models/proposal_template', formats: [:json], proposal_template: proposal_template
  end
end
