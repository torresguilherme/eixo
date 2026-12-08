FactoryBot.define do
  factory :task do
    sequence(:title) { |n| "Task #{n}" }
    status { 'open' }

    after(:build) do |task, _evaluator|
      task.account ||= create(:account)
    end

    trait :done do
      status { 'done' }
    end
  end
end
