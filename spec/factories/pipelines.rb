FactoryBot.define do
  factory :pipeline do
    account
    sequence(:name) { |n| "Pipeline #{n}" }
    description { 'Sales pipeline' }
    is_default { false }
    position { 0 }
  end
end
