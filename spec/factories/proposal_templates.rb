FactoryBot.define do
  factory :proposal_template do
    account
    sequence(:name) { |n| "Template #{n}" }
    kind { 'proposal' }
    body { 'Corpo do modelo' }
    active { true }
    position { 0 }

    trait :document do
      kind { 'document' }
    end
  end
end
