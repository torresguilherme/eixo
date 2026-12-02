json.payload do
  json.partial! 'api/v1/models/catalog_category', formats: [:json], catalog_category: @catalog_category
end
