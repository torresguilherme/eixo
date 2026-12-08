json.payload do
  json.stages @columns do |column|
    json.partial! 'api/v1/models/pipeline_stage', formats: [:json], pipeline_stage: column[:stage]

    json.meta do
      json.count column[:count]
      json.page column[:page]
      json.has_more column[:has_more]
    end

    json.deals do
      json.array! column[:deals] do |deal|
        json.partial! 'api/v1/models/deal', formats: [:json], deal: deal
      end
    end
  end
end
