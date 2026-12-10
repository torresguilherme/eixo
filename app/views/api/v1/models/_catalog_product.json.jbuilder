json.partial! 'api/v1/models/catalog_product_summary', formats: [:json], catalog_product: catalog_product

json.available_stock catalog_product.available_stock

json.variants(catalog_product.catalog_product_variants.sort_by { |variant| [variant.position, variant.id] }) do |variant|
  json.partial! 'api/v1/models/catalog_product_variant', formats: [:json], catalog_product_variant: variant
end

# A component product removed in the background can briefly leave a dangling
# line; skip it instead of raising until the destroy job clears the row.
live_components = catalog_product.components.reject { |component| component.component_product.nil? }

json.components live_components do |component|
  json.id component.id
  json.quantity component.quantity.to_f
  json.component_product_id component.component_product_id
  json.component_product do
    json.id component.component_product.id
    json.name component.component_product.name
    json.sku component.component_product.sku
    json.stock_quantity component.component_product.stock_quantity.to_f
  end
end
