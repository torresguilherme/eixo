json.payload do
  json.partial! 'api/v1/models/finance_category', formats: [:json], finance_category: @finance_category
end
