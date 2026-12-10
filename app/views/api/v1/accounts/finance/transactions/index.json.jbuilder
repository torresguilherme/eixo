json.meta do
  json.count @finance_transactions_count
  json.current_page @current_page
end

json.payload do
  json.array! @finance_transactions do |finance_transaction|
    json.partial! 'api/v1/models/finance_transaction', formats: [:json], finance_transaction: finance_transaction
  end
end
