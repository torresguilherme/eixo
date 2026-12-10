json.id catalog_stock_movement.id
json.account_id catalog_stock_movement.account_id
json.catalog_product_id catalog_stock_movement.catalog_product_id
json.catalog_product_variant_id catalog_stock_movement.catalog_product_variant_id
json.user_id catalog_stock_movement.user_id
json.movement_type catalog_stock_movement.movement_type
json.quantity catalog_stock_movement.quantity.to_f
json.unit_cost catalog_stock_movement.unit_cost.to_f
json.reason catalog_stock_movement.reason
json.reference catalog_stock_movement.reference
json.occurred_at catalog_stock_movement.occurred_at&.to_i
json.created_at catalog_stock_movement.created_at.to_i
json.updated_at catalog_stock_movement.updated_at.to_i

json.user do
  if catalog_stock_movement.user
    json.id catalog_stock_movement.user.id
    json.name catalog_stock_movement.user.name
  end
end

json.variant do
  if catalog_stock_movement.catalog_product_variant
    json.id catalog_stock_movement.catalog_product_variant.id
    json.name catalog_stock_movement.catalog_product_variant.name
  end
end
