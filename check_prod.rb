p = CatalogProduct.find(2)
puts "RESULT product2 attrs=#{p.attributes.slice('catalog_category_id','catalog_supplier_id','price','name').inspect}"
puts "RESULT columns=#{CatalogProduct.column_names.inspect}"
p1 = CatalogProduct.find(1)
puts "RESULT product1 attrs=#{p1.attributes.slice('catalog_category_id','catalog_supplier_id','price','name').inspect}"
