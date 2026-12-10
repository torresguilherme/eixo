FactoryBot.define do
  factory :crm_task do
    account
    sequence(:title) { |n| "Follow up #{n}" }
    due_at { 1.day.from_now }
  end
end
