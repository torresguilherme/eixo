json.payload do
  json.partial! 'api/v1/models/pipeline_stage', formats: [:json], pipeline_stage: @pipeline_stage
end
