json.payload do
  json.array! @catalog_categories do |catalog_category|
    json.partial! 'api/v1/models/catalog_category', formats: [:json], catalog_category: catalog_category
  end
end
