c = CatalogCategory.find_by(name: 'E2E Categoria')
sup = CatalogSupplier.order(:id).last
puts "RESULT category=#{c&.id} total=#{CatalogCategory.count}"
puts "RESULT category_cols=#{CatalogCategory.column_names.inspect}"
puts "RESULT last_supplier=#{sup&.attributes.slice('id','name')} total=#{CatalogSupplier.count}"
