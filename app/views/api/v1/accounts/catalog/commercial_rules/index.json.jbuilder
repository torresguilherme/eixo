json.payload do
  json.array! @rules, partial: 'api/v1/accounts/catalog/commercial_rules/rule', formats: [:json], as: :rule
end
json.meta do
  json.book_version @book_version
end
