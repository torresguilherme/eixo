FactoryBot.define do
  factory :catalog_category do
    account
    sequence(:name) { |n| "Category #{n}" }
    description { 'Category description' }
    position { 0 }
    active { true }
  end
end
