json.payload do
  json.array! @catalog_stock_movements do |catalog_stock_movement|
    json.partial! 'api/v1/models/catalog_stock_movement', formats: [:json], catalog_stock_movement: catalog_stock_movement
  end
end
