json.payload do
  json.partial! 'api/v1/models/finance_transaction', formats: [:json], finance_transaction: @finance_transaction
end
