json.payload do
  json.array! @pipeline_stages do |pipeline_stage|
    json.partial! 'api/v1/models/pipeline_stage', formats: [:json], pipeline_stage: pipeline_stage
  end
end
