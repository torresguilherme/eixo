json.payload do
  json.array! @finance_categories do |finance_category|
    json.partial! 'api/v1/models/finance_category', formats: [:json], finance_category: finance_category
  end
end
