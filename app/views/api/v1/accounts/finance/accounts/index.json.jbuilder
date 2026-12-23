json.payload do
  json.array! @finance_accounts do |finance_account|
    json.partial! 'api/v1/models/finance_account', formats: [:json], finance_account: finance_account,
                                                                        finance_account_balances: @balances
  end
end
