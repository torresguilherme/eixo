json.payload do
  json.array! @catalog_products do |catalog_product|
    json.partial! 'api/v1/models/catalog_product_summary', formats: [:json], catalog_product: catalog_product
  end
end
