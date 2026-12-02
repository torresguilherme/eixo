FactoryBot.define do
  factory :catalog_supplier do
    account
    sequence(:name) { |n| "Supplier #{n}" }
    document { '12345678000199' }
    email { 'supplier@example.com' }
    phone { '+5511999999999' }
    active { true }
  end
end
