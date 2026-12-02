FactoryBot.define do
  factory :consultation do
    account
    contact { association :contact, account: account }
    status { 'scheduled' }
    scheduled_at { 1.day.from_now }
  end
end
