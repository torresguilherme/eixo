c = CatalogCategory.find_by(name: 'E2E Categoria')
puts "RESULT category=#{c&.id} desc=#{c&.description} total=#{CatalogCategory.count}"
s = CatalogSupplier.find_by(name: 'E2E Fornecedor')
puts "RESULT supplier=#{s&.id} doc=#{s&.document} total=#{CatalogSupplier.count}"
v = CatalogProductVariant.find_by(sku: 'E2E-WA-V1')
puts "RESULT variant=#{v&.id} name=#{v&.name} price=#{v&.price} stock=#{v&.stock_quantity} total=#{CatalogProductVariant.count}"
m = CatalogStockMovement.order(:id).last
puts "RESULT movement=#{m&.id} kind=#{m&.movement_type rescue m&.kind} qty=#{m&.quantity} variant=#{m&.catalog_product_variant_id} total=#{CatalogStockMovement.count}"
