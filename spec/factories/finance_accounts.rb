FactoryBot.define do
  factory :finance_account do
    account
    sequence(:name) { |n| "Conta #{n}" }
    kind { 'bank' }
    currency { 'BRL' }
    opening_balance { 0 }
    active { true }
  end
end
