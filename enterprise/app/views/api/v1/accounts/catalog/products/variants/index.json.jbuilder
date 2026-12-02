json.payload do
  json.array! @catalog_product_variants do |catalog_product_variant|
    json.partial! 'api/v1/models/catalog_product_variant', formats: [:json], catalog_product_variant: catalog_product_variant
  end
end
