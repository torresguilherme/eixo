json.id finance_account.id
json.account_id finance_account.account_id
json.name finance_account.name
json.kind finance_account.kind
json.currency finance_account.currency
json.opening_balance finance_account.opening_balance.to_f
json.current_balance finance_account_balances[finance_account.id].to_f if local_assigns[:finance_account_balances]
json.active finance_account.active
json.created_at finance_account.created_at.to_i
json.updated_at finance_account.updated_at.to_i
