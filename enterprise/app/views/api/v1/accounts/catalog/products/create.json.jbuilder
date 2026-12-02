json.payload do
  json.partial! 'api/v1/models/catalog_product', formats: [:json], catalog_product: @catalog_product
end
