FactoryBot.define do
  factory :automation_flow do
    account
    sequence(:name) { |n| "Salesbot flow #{n}" }
    event_name { 'deal_created' }
    conditions { [] }

    # Builds an ordered step set the way the builder sends it (array order wins).
    transient do
      steps_attributes { [] }
    end

    after(:build) do |flow, evaluator|
      flow.ordered_steps = evaluator.steps_attributes if evaluator.steps_attributes.any?
    end

    trait :conversation_event do
      event_name { 'conversation_created' }
    end
  end
end
