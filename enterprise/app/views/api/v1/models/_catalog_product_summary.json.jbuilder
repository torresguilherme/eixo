json.id catalog_product.id
json.account_id catalog_product.account_id
json.name catalog_product.name
json.sku catalog_product.sku
json.description catalog_product.description
json.product_type catalog_product.product_type
json.unit catalog_product.unit
json.price catalog_product.price.to_f
json.cost catalog_product.cost.to_f
json.track_inventory catalog_product.track_inventory
json.stock_quantity catalog_product.stock_quantity.to_f
json.minimum_stock catalog_product.minimum_stock.to_f
json.low_stock catalog_product.low_stock?
json.active catalog_product.active
json.catalog_category_id catalog_product.catalog_category_id
json.catalog_supplier_id catalog_product.catalog_supplier_id
json.created_at catalog_product.created_at.to_i
json.updated_at catalog_product.updated_at.to_i

json.catalog_category do
  if catalog_product.catalog_category
    json.id catalog_product.catalog_category.id
    json.name catalog_product.catalog_category.name
  end
end

json.catalog_supplier do
  if catalog_product.catalog_supplier
    json.id catalog_product.catalog_supplier.id
    json.name catalog_product.catalog_supplier.name
  end
end
