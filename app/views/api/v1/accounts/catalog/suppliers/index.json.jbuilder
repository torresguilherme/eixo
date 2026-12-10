json.payload do
  json.array! @catalog_suppliers do |catalog_supplier|
    json.partial! 'api/v1/models/catalog_supplier', formats: [:json], catalog_supplier: catalog_supplier
  end
end
