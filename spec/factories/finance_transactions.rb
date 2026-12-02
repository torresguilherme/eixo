FactoryBot.define do
  factory :finance_transaction do
    account
    finance_account { association :finance_account, account: account }
    sequence(:description) { |n| "Lançamento #{n}" }
    kind { 'income' }
    status { 'planned' }
    amount { 100.0 }
    due_date { Time.zone.today }
  end
end
