json.payload do
  json.partial! 'api/v1/models/catalog_supplier', formats: [:json], catalog_supplier: @catalog_supplier
end
