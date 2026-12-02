FactoryBot.define do
  factory :finance_category do
    account
    sequence(:name) { |n| "Categoria #{n}" }
    kind { 'income' }
    active { true }
  end
end
