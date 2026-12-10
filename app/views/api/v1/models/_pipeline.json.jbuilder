json.id pipeline.id
json.name pipeline.name
json.description pipeline.description
json.is_default pipeline.is_default
json.position pipeline.position
json.account_id pipeline.account_id
json.created_at pipeline.created_at.to_i
json.updated_at pipeline.updated_at.to_i

json.pipeline_stages(pipeline.pipeline_stages.sort_by { |stage| [stage.position, stage.id] }) do |stage|
  json.partial! 'api/v1/models/pipeline_stage', formats: [:json], pipeline_stage: stage
end
