json.payload do
  json.partial! 'api/v1/models/catalog_product_variant', formats: [:json], catalog_product_variant: @catalog_product_variant
end
