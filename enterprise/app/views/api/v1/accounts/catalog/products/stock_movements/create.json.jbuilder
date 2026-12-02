json.payload do
  json.partial! 'api/v1/models/catalog_stock_movement', formats: [:json], catalog_stock_movement: @catalog_stock_movement
end
