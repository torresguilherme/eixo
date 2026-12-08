p = CatalogProduct.find(2)
puts "RESULT product2 category=#{p.catalog_category&.name.inspect} (#{p.catalog_category_id.inspect}) supplier=#{p.catalog_supplier&.name.inspect} (#{p.catalog_supplier_id.inspect}) price=#{p.price}"
